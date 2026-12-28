<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\LedgerService;
use App\Core\Request;
use App\Core\Response;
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
        $txnRef = $req->str('txn_ref') ?: null;

        $minDeposit = $this->settingInt('min_deposit', 100);
        if (!is_finite($amount) || $amount < $minDeposit) {
            Response::error("Minimum deposit is ₹$minDeposit", 422);
        }

        $pdo = Database::pdo();
        if ($txnRef !== null) {
            $dup = $pdo->prepare(
                'SELECT id FROM wallet_requests WHERE type = "deposit" AND txn_ref = ? AND status IN ("pending", "approved") LIMIT 1'
            );
            $dup->execute([$txnRef]);
            if ($dup->fetch()) {
                Response::error('A deposit request with this UTR / Transaction ID already exists', 409);
            }
        }

        $ins = $pdo->prepare(
            'INSERT INTO wallet_requests (user_id, type, method, amount, status, txn_ref)
             VALUES (?, "deposit", ?, ?, "pending", ?)'
        );
        $ins->execute([(int) $user['id'], $method, $amount, $txnRef]);

        Response::ok([
            'request_id' => (int) $pdo->lastInsertId(),
            'status' => 'pending',
        ], 'Deposit request submitted', 201);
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
        $st = Database::pdo()->prepare('SELECT value_json FROM app_settings WHERE setting_key = "main" LIMIT 1');
        $st->execute();
        $row = $st->fetch();
        if (!$row) {
            return $default;
        }
        $cfg = json_decode((string) $row['value_json'], true);
        return isset($cfg[$key]) ? (int) $cfg[$key] : $default;
    }
}
