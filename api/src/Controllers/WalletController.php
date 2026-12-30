<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Config\Env;
use App\Core\LedgerService;
use App\Core\MarketScheduleHelper;
use App\Core\Request;
use App\Core\Response;
use App\Core\Settings;
use PDO;
use Throwable;

final class WalletController
{
    public function passbook(Request $req, array $params, array $user): never
    {
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT id, direction, source, amount, balance_before, balance_after, remark, created_at
             FROM wallet_transactions
             WHERE user_id = ?
             ORDER BY id DESC
             LIMIT 100'
        );
        $st->execute([(int) $user['id']]);

        Response::ok([
            'wallet_balance' => (float) $user['wallet_balance'],
            'transactions' => $st->fetchAll(),
        ]);
    }

    public function getBankDetails(Request $req, array $params, array $user): never
    {
        $st = Database::pdo()->prepare('SELECT * FROM user_bank_accounts WHERE user_id = ? LIMIT 1');
        $st->execute([(int) $user['id']]);
        Response::ok($st->fetch() ?: null);
    }

    public function saveBankDetails(Request $req, array $params, array $user): never
    {
        $bankName = $req->str('bank_name');
        $holderName = $req->str('holder_name');
        $accNo = $req->str('account_number');
        $ifsc = strtoupper($req->str('ifsc_code'));

        if ($bankName === '' || $holderName === '' || strlen($accNo) < 6) {
            Response::error('Valid bank name, holder name, and account number are required', 422);
        }
        if (!preg_match('/^[A-Z]{4}0[A-Z0-9]{6}$/', $ifsc)) {
            Response::error('Invalid IFSC code format', 422);
        }

        $gpay = $req->str('gpay_number') ?: null;
        $phonepe = $req->str('phonepe_number') ?: null;
        $paytm = $req->str('paytm_number') ?: null;

        $pdo = Database::pdo();
        $pdo->prepare(
            'INSERT INTO user_bank_accounts
             (user_id, bank_name, holder_name, account_number, ifsc_code, gpay_number, phonepe_number, paytm_number)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE
               bank_name = VALUES(bank_name),
               holder_name = VALUES(holder_name),
               account_number = VALUES(account_number),
               ifsc_code = VALUES(ifsc_code),
               gpay_number = COALESCE(VALUES(gpay_number), gpay_number),
               phonepe_number = COALESCE(VALUES(phonepe_number), phonepe_number),
               paytm_number = COALESCE(VALUES(paytm_number), paytm_number)'
        )->execute([(int) $user['id'], $bankName, $holderName, $accNo, $ifsc, $gpay, $phonepe, $paytm]);

        Response::ok(null, 'Bank details saved');
    }

    public function depositRequest(Request $req, array $params, array $user): never
    {
        $rawAmt = $req->body()['amount'] ?? 0;
        if (!is_numeric($rawAmt)) {
            Response::error('Invalid deposit amount', 422);
        }
        $amount = round((float) $rawAmt, 2);
        $method = $req->str('method', 'upi_auto');
        $txnRef = preg_replace('/\s+/', '', $req->str('txn_ref')) ?: null;

        $minDeposit = $this->settingInt('min_deposit', 100);
        if (!is_finite($amount) || $amount < $minDeposit) {
            Response::error("Minimum deposit is ₹$minDeposit", 422);
        }
        $maxDeposit = $this->settingInt('max_deposit', 0);
        if ($maxDeposit > 0 && $amount > $maxDeposit) {
            Response::error("Maximum deposit is ₹$maxDeposit", 422);
        }

        // The balance is added at once, without checking that the payment arrived.
        // AUTO_APPROVE_DEPOSITS=false in .env makes deposits wait for an admin again,
        // and so does a payment the player has no UTR for.
        $auto = $txnRef !== null && Env::bool('AUTO_APPROVE_DEPOSITS', true);
        if ($auto && !preg_match('/^[A-Za-z0-9]{6,40}$/D', $txnRef)) {
            Response::error('Enter a valid UTR / Transaction ID', 422);
        }

        $pdo = Database::pdo();
        // One request at a time per UTR, so sending it twice together cannot credit it twice.
        $lock = 'deposit_' . md5($txnRef !== null ? strtolower($txnRef) : 'user' . (int) $user['id']);
        $lockSt = $pdo->prepare('SELECT GET_LOCK(?, 5)');
        $lockSt->execute([$lock]);
        if ((int) $lockSt->fetchColumn() !== 1) {
            Response::error('Please try again', 409);
        }
        if ($txnRef !== null) {
            $dup = $pdo->prepare(
                'SELECT id FROM wallet_requests WHERE type = "deposit" AND txn_ref = ? AND status IN ("pending", "approved") LIMIT 1'
            );
            $dup->execute([$txnRef]);
            if ($dup->fetch()) {
                Response::error('A deposit request with this UTR / Transaction ID already exists', 409);
            }
        } else {
            $open = $pdo->prepare(
                'SELECT COUNT(*) FROM wallet_requests
                 WHERE user_id = ? AND type = "deposit" AND status = "pending" AND txn_ref IS NULL'
            );
            $open->execute([(int) $user['id']]);
            if ((int) $open->fetchColumn() >= 3) {
                Response::error('Your earlier deposit requests are still waiting for approval', 409);
            }
        }

        $result = Database::transaction(static function (PDO $tx) use ($user, $method, $amount, $txnRef, $auto): array {
            $status = $auto ? 'approved' : 'pending';
            $done = $auto ? date('Y-m-d H:i:s') : null;
            // The UTR of a payment sent without one earlier completes that request,
            // or an admin could approve the same payment a second time.
            $id = 0;
            if ($txnRef !== null) {
                $open = $tx->prepare(
                    'SELECT id FROM wallet_requests
                     WHERE user_id = ? AND type = "deposit" AND status = "pending" AND txn_ref IS NULL
                       AND amount = ? AND created_at >= NOW() - INTERVAL 1 DAY
                     ORDER BY id LIMIT 1 FOR UPDATE'
                );
                $open->execute([(int) $user['id'], $amount]);
                $id = (int) $open->fetchColumn();
            }
            if ($id > 0) {
                $tx->prepare('UPDATE wallet_requests SET status = ?, txn_ref = ?, processed_at = ? WHERE id = ?')
                    ->execute([$status, $txnRef, $done, $id]);
            } else {
                $tx->prepare(
                    'INSERT INTO wallet_requests (user_id, type, method, amount, status, txn_ref, processed_at)
                     VALUES (?, "deposit", ?, ?, ?, ?, ?)'
                )->execute([(int) $user['id'], $method, $amount, $status, $txnRef, $done]);
                $id = (int) $tx->lastInsertId();
            }
            $out = ['request_id' => $id, 'status' => $status];
            if ($auto) {
                $out['wallet_balance'] =
                    LedgerService::apply($tx, (int) $user['id'], 'credit', 'deposit', $amount, "Deposit approved #$id", $id);
            }
            return $out;
        });

        Response::ok($result, $auto ? 'Deposit successful' : 'Deposit request submitted', 201);
    }

    public function withdrawRequest(Request $req, array $params, array $user): never
    {
        $rawAmt = $req->body()['amount'] ?? 0;
        if (!is_numeric($rawAmt)) {
            Response::error('Invalid withdrawal amount', 422);
        }
        $amount = round((float) $rawAmt, 2);
        $method = strtolower($req->str('method', 'bank'));
        $payoutDetail = $req->str('payout_detail');

        $minWithdraw = $this->settingInt('min_withdraw', 1000);
        if (!is_finite($amount) || $amount < $minWithdraw) {
            Response::error("Minimum withdrawal is ₹$minWithdraw", 422);
        }
        $maxWithdraw = $this->settingInt('max_withdraw', 0);
        if ($maxWithdraw > 0 && $amount > $maxWithdraw) {
            Response::error("Maximum withdrawal is ₹$maxWithdraw", 422);
        }
        $blocked = Settings::withdrawBlockedReason(MarketScheduleHelper::now());
        if ($blocked !== null) {
            Response::error($blocked, 422);
        }
        if (!in_array($method, ['gpay', 'phonepe', 'paytm', 'bank'], true)) {
            Response::error('Invalid withdrawal method', 422);
        }

        try {
            $result = Database::transaction(function ($tx) use ($user, $amount, $method, $payoutDetail): array {
                $detail = $payoutDetail;
                if ($detail === '') {
                    $bSt = $tx->prepare('SELECT bank_name, account_number, ifsc_code, gpay_number, phonepe_number, paytm_number FROM user_bank_accounts WHERE user_id = ? LIMIT 1');
                    $bSt->execute([(int) $user['id']]);
                    $bank = $bSt->fetch();
                    if ($method === 'bank') {
                        if (!$bank || empty($bank['account_number'])) {
                            throw new \RuntimeException('Please add bank details first');
                        }
                        $detail = $bank['bank_name'] . ' / ' . $bank['account_number'] . ' / ' . $bank['ifsc_code'];
                    } elseif ($method === 'gpay') {
                        $detail = (string) ($bank['gpay_number'] ?? $user['mobile'] ?? '');
                    } elseif ($method === 'phonepe') {
                        $detail = (string) ($bank['phonepe_number'] ?? $user['mobile'] ?? '');
                    } elseif ($method === 'paytm') {
                        $detail = (string) ($bank['paytm_number'] ?? $user['mobile'] ?? '');
                    }
                }

                $ins = $tx->prepare(
                    'INSERT INTO wallet_requests (user_id, type, method, amount, status, payout_detail)
                     VALUES (?, "withdraw", ?, ?, "pending", ?)'
                );
                $ins->execute([(int) $user['id'], $method, $amount, $detail !== '' ? $detail : null]);
                $reqId = (int) $tx->lastInsertId();

                $balanceAfter = LedgerService::apply(
                    $tx,
                    (int) $user['id'],
                    'debit',
                    'withdraw',
                    $amount,
                    "Withdraw request #$reqId ($method)",
                    $reqId
                );

                return ['request_id' => $reqId, 'wallet_balance' => $balanceAfter];
            });

            Response::ok($result, 'Withdrawal request submitted', 201);
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
    }

    public function requests(Request $req, array $params, array $user): never
    {
        $type = $req->query('type');
        $sql = 'SELECT id, type, method, amount, status, txn_ref, payout_detail, admin_note, created_at, processed_at
                FROM wallet_requests
                WHERE user_id = ?';
        $args = [(int) $user['id']];

        if (in_array($type, ['deposit', 'withdraw'], true)) {
            $sql .= ' AND type = ?';
            $args[] = $type;
        }
        $sql .= ' ORDER BY id DESC LIMIT 100';

        $st = Database::pdo()->prepare($sql);
        $st->execute($args);
        Response::ok($st->fetchAll());
    }

    private function settingInt(string $key, int $default): int
    {
        return (int) Settings::number(Settings::group('main'), $key, $default);
    }
}
