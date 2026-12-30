<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\GameSettlementHelper;
use App\Core\HindiNames;
use App\Core\LedgerService;
use App\Core\MarketScheduleHelper;
use App\Core\PasswordVault;
use App\Core\Request;
use App\Core\Response;
use App\Core\SattaSyncService;
use App\Core\Schema;
use App\Core\Settings;
use App\Core\SideGames;
use PDO;
use Throwable;

final class AdminController
{
    public function dashboard(Request $req): never
    {
        $pdo = Database::pdo();
        $date = self::day($req->query('date'));
        $marketId = $req->queryInt('market_id', 0);
        $session = strtolower($req->query('session', 'open'));

        $live = Schema::has('users.deleted_at') ? 'deleted_at IS NULL' : '1 = 1';
        $count = static function (string $sql) use ($pdo, $date): int {
            $st = $pdo->prepare($sql);
            $st->execute([$date]);
            return (int) $st->fetchColumn();
        };
        $kpis = [
            // The day's figures; totals count the users registered until then.
            'users' => $count("SELECT COUNT(*) FROM users WHERE $live AND created_at < ? + INTERVAL 1 DAY"),
            'approved_users' => $count(
                "SELECT COUNT(*) FROM users WHERE is_active = 1 AND $live AND created_at < ? + INTERVAL 1 DAY"
            ),
            'unapproved_users' => $count(
                "SELECT COUNT(*) FROM users WHERE is_active = 0 AND $live AND created_at < ? + INTERVAL 1 DAY"
            ),
            'today_registration' => $count("SELECT COUNT(*) FROM users WHERE $live AND DATE(created_at) = ?"),
            'today_new_users_deposit' => $count(
                'SELECT COUNT(DISTINCT w.user_id) FROM wallet_requests w
                 INNER JOIN users u ON u.id = w.user_id AND DATE(u.created_at) = DATE(w.created_at)
                 WHERE w.type = "deposit" AND w.status = "approved" AND DATE(w.created_at) = ?'
            ),
            'players_today' => $count('SELECT COUNT(DISTINCT user_id) FROM bids WHERE bid_date = ?'),
            // Only the latest login is stored, so an older day counts the users who have not come back since.
            'login_today' => $count("SELECT COUNT(*) FROM users WHERE $live AND DATE(last_login_at) = ?"),
        ];

        // Single Ank (0-9) breakdown (points + count)
        $ankSql = 'SELECT number_val, COUNT(*) AS bid_count, COALESCE(SUM(points), 0) AS total_points
                   FROM bids
                   WHERE bid_date = ? AND mode_key IN ("single_digits", "single_digits_bulk")
                     AND status != "reverted"';
        $ankArgs = [$date];
        if ($marketId > 0) {
            $ankSql .= ' AND market_id = ?';
            $ankArgs[] = $marketId;
        }
        if (in_array($session, ['open', 'close'], true)) {
            $ankSql .= ' AND session = ?';
            $ankArgs[] = $session;
        }
        $ankSql .= ' GROUP BY number_val';
        $ankSt = $pdo->prepare($ankSql);
        $ankSt->execute($ankArgs);

        $singleAnk = array_fill(0, 10, 0.0);
        $singleAnkCounts = array_fill(0, 10, 0);
        foreach ($ankSt->fetchAll() as $r) {
            $d = (int) $r['number_val'];
            if ($d >= 0 && $d <= 9) {
                $singleAnk[$d] = (float) $r['total_points'];
                $singleAnkCounts[$d] = (int) $r['bid_count'];
            }
        }

        // Financial Summary for date (and optional market_id)
        $finSql = 'SELECT COALESCE(SUM(points), 0) AS total_bid, COALESCE(SUM(won_amount), 0) AS total_win
                   FROM bids WHERE bid_date = ? AND status != "reverted"';
        $finArgs = [$date];
        if ($marketId > 0) {
            $finSql .= ' AND market_id = ?';
            $finArgs[] = $marketId;
        }
        $finSt = $pdo->prepare($finSql);
        $finSt->execute($finArgs);
        $fin = $finSt->fetch();
        $totalBid = (float) ($fin['total_bid'] ?? 0);
        $totalWin = (float) ($fin['total_win'] ?? 0);

        $wSt = $pdo->prepare(
            'SELECT
               COALESCE(SUM(CASE WHEN type = "withdraw" AND status = "pending" THEN amount ELSE 0 END), 0) AS withdraw_pending,
               COALESCE(SUM(CASE WHEN type = "deposit" AND status = "approved" THEN amount ELSE 0 END), 0) AS upi_deposit
             FROM wallet_requests WHERE DATE(created_at) = ?'
        );
        $wSt->execute([$date]);
        $wRow = $wSt->fetch();
        // Players pay by UPI in the app; what an admin adds is a ledger entry of its own.
        $manual = $pdo->prepare(
            'SELECT COALESCE(SUM(amount), 0) FROM wallet_transactions
             WHERE source = "admin" AND direction = "credit" AND DATE(created_at) = ?'
        );
        $manual->execute([$date]);

        $recent = $pdo->prepare(
            'SELECT w.id, w.user_id, u.name AS user_name, u.mobile, w.amount, w.status, w.created_at
             FROM wallet_requests w
             INNER JOIN users u ON u.id = w.user_id
             WHERE w.type = "deposit" AND DATE(w.created_at) = ?
             ORDER BY w.id DESC LIMIT 50'
        );
        $recent->execute([$date]);

        $markets = $pdo->query('SELECT * FROM markets ORDER BY open_time ASC, sort_order ASC, id ASC')->fetchAll();
        $markets = array_values(array_filter(
            $markets,
            MarketScheduleHelper::isListed(...)
        ));

        Response::ok([
            'kpis' => $kpis,
            'markets' => $markets,
            'single_ank' => $singleAnk,
            'single_ank_counts' => $singleAnkCounts,
            'financial_summary' => [
                'total_bid_amount' => $totalBid,
                'total_winning_amount' => $totalWin,
                'total_profit_amount' => round($totalBid - $totalWin, 2),
                'withdraw_request_pending' => (float) ($wRow['withdraw_pending'] ?? 0),
                'total_deposit_upi' => (float) ($wRow['upi_deposit'] ?? 0),
                'add_funds_manual' => (float) $manual->fetchColumn(),
            ],
            'recent_deposits' => $recent->fetchAll(),
            'overdue_results_count' => count($this->fetchOverdueResults($pdo)),
        ]);
    }

    /**
     * Returns all active markets where open or close time has passed (today or yesterday overnight)
     * and the result is still undeclared — allowing vendors to manually declare overdue/stuck games.
     *
     * @return array<int, array<string, mixed>>
     */
    private function fetchOverdueResults(\PDO $pdo): array
    {
        $now = MarketScheduleHelper::now();
        $nowSec = ((int) $now->format('H') * 3600) + ((int) $now->format('i') * 60) + (int) $now->format('s');
        $today = $now->format('Y-m-d');
        $yesterday = $now->modify('-1 day')->format('Y-m-d');

        $markets = $pdo->query(
            'SELECT * FROM markets WHERE is_active = 1 ORDER BY open_time ASC, id ASC'
        )->fetchAll();

        $rSt = $pdo->prepare(
            'SELECT market_id, result_date, open_panna, open_digit, close_digit, close_panna
             FROM market_results WHERE result_date IN (?, ?)'
        );
        $rSt->execute([$today, $yesterday]);
        $resultMap = [];
        foreach ($rSt->fetchAll() as $res) {
            $resultMap[$res['market_id'] . ':' . $res['result_date']] = $res;
        }

        // Count pending bids per (market_id, bid_date, session)
        $bSt = $pdo->prepare(
            'SELECT market_id, bid_date, session, COUNT(*) AS bid_count, COALESCE(SUM(points), 0) AS total_points
             FROM bids
             WHERE bid_date IN (?, ?) AND status = "pending"
             GROUP BY market_id, bid_date, session'
        );
        $bSt->execute([$today, $yesterday]);
        $bidStats = [];
        foreach ($bSt->fetchAll() as $b) {
            $k = $b['market_id'] . ':' . $b['bid_date'] . ':' . $b['session'];
            $bidStats[$k] = [
                'count' => (int) $b['bid_count'],
                'points' => (float) $b['total_points'],
            ];
        }

        $overdue = [];
        foreach ($markets as $m) {
            if (($m['category'] ?? 'main') !== 'main' || !empty($m['deleted_at'])) {
                continue;
            }
            $mid = (int) $m['id'];
            $openTime = (string) $m['open_time'];
            $closeTime = (string) $m['close_time'];
            $openSec = MarketScheduleHelper::toSeconds($openTime);
            $closeSec = MarketScheduleHelper::toSeconds($closeTime);
            $isOvernight = $closeSec <= $openSec;

            // Check yesterday's draw for overnight markets OR if there are still pending bids from yesterday
            $datesToCheck = [];
            if ($isOvernight && $nowSec < max($closeSec, 6 * 3600)) {
                $datesToCheck[] = ['date' => $yesterday, 'checkOpen' => true, 'checkClose' => ($nowSec >= $closeSec)];
            } else {
                // Today's draw
                $datesToCheck[] = ['date' => $today, 'checkOpen' => ($nowSec >= $openSec), 'checkClose' => (!$isOvernight && $nowSec >= $closeSec)];
                // Yesterday's draw only if it still has undeclared result AND pending bids
                $yRes = $resultMap["$mid:$yesterday"] ?? null;
                $yHasPending = (
                    ($bidStats["$mid:$yesterday:open"]['count'] ?? 0) > 0 ||
                    ($bidStats["$mid:$yesterday:close"]['count'] ?? 0) > 0 ||
                    ($bidStats["$mid:$yesterday:full"]['count'] ?? 0) > 0
                );
                if ($yHasPending && (empty($yRes['open_panna']) || empty($yRes['close_panna']))) {
                    $datesToCheck[] = ['date' => $yesterday, 'checkOpen' => true, 'checkClose' => true];
                }
            }

            foreach ($datesToCheck as $chk) {
                $d = $chk['date'];
                if (!MarketScheduleHelper::playsOn($m, $d)) {
                    continue;
                }
                $res = $resultMap["$mid:$d"] ?? null;
                $openMissing = empty($res['open_panna']);
                $closeMissing = empty($res['close_panna']);

                if ($chk['checkOpen'] && $openMissing) {
                    $bs = $bidStats["$mid:$d:open"] ?? ['count' => 0, 'points' => 0.0];
                    $overdue[] = [
                        'market_id' => $mid,
                        'market_name' => $m['name'],
                        'result_date' => $d,
                        'session' => 'open',
                        'scheduled_time' => $openTime,
                        'open_time' => $openTime,
                        'close_time' => $closeTime,
                        'open_declared' => false,
                        'pending_bids_count' => $bs['count'],
                        'pending_points' => $bs['points'],
                    ];
                }

                if ($chk['checkClose'] && $closeMissing) {
                    $cStat = $bidStats["$mid:$d:close"] ?? ['count' => 0, 'points' => 0.0];
                    $fStat = $bidStats["$mid:$d:full"] ?? ['count' => 0, 'points' => 0.0];
                    $overdue[] = [
                        'market_id' => $mid,
                        'market_name' => $m['name'],
                        'result_date' => $d,
                        'session' => 'close',
                        'scheduled_time' => $closeTime,
                        'open_time' => $openTime,
                        'close_time' => $closeTime,
                        'open_declared' => !$openMissing,
                        'pending_bids_count' => $cStat['count'] + $fStat['count'],
                        'pending_points' => round($cStat['points'] + $fStat['points'], 2),
                    ];
                }
            }
        }

        // Prioritize games that actually have pending bids waiting to be settled
        usort($overdue, static function (array $a, array $b): int {
            $bCmp = ($b['pending_bids_count'] > 0 ? 1 : 0) <=> ($a['pending_bids_count'] > 0 ? 1 : 0);
            if ($bCmp !== 0) {
                return $bCmp;
            }
            $dateCmp = strcmp((string) $b['result_date'], (string) $a['result_date']);
            if ($dateCmp !== 0) {
                return $dateCmp;
            }
            return strcmp((string) $a['scheduled_time'], (string) $b['scheduled_time']);
        });

        return $overdue;
    }

    public function pendingOverdueResults(Request $req): never
    {
        Response::ok($this->fetchOverdueResults(Database::pdo()));
    }

    public function users(Request $req): never
    {
        $q = $req->query('q');
        $filter = strtolower($req->query('filter', 'all'));
        $day = self::day($req->query('date'));
        $page = max(1, $req->queryInt('page', 1));
        $limit = min(100, max(10, $req->queryInt('limit', 25)));
        $offset = ($page - 1) * $limit;

        $conds = Schema::has('users.deleted_at') ? ['u.deleted_at IS NULL'] : [];
        $args = [];
        if ($q !== '') {
            $conds[] = '(u.name LIKE ? OR u.mobile LIKE ?)';
            $args[] = "%$q%";
            $args[] = "%$q%";
        }

        switch ($filter) {
            case 'approved':
                $conds[] = 'u.is_active = 1';
                break;
            case 'unapproved':
                $conds[] = 'u.is_active = 0';
                break;
            case 'today_reg':
                $conds[] = 'DATE(u.created_at) = ?';
                $args[] = $day;
                break;
            case 'today_new_deposit':
                $conds[] = 'DATE(u.created_at) = ? AND EXISTS (
                    SELECT 1 FROM wallet_requests w
                    WHERE w.user_id = u.id AND w.type = "deposit" AND w.status = "approved"
                      AND DATE(w.created_at) = DATE(u.created_at)
                )';
                $args[] = $day;
                break;
            case 'players_today':
                $conds[] = 'EXISTS (SELECT 1 FROM bids b WHERE b.user_id = u.id AND b.bid_date = ?)';
                $args[] = $day;
                break;
            case 'login_today':
                $conds[] = 'DATE(u.last_login_at) = ?';
                $args[] = $day;
                break;
        }

        $where = count($conds) > 0 ? ('WHERE ' . implode(' AND ', $conds)) : '';

        $pdo = Database::pdo();
        $cSt = $pdo->prepare("SELECT COUNT(*) FROM users u $where");
        $cSt->execute($args);
        $total = (int) $cSt->fetchColumn();

        $st = $pdo->prepare(
            "SELECT u.id, u.name, u.mobile, u.email, u.wallet_balance, u.can_bet, u.is_active, u.last_login_at, u.created_at
             FROM users u $where ORDER BY u.id DESC LIMIT $limit OFFSET $offset"
        );
        $st->execute($args);

        Response::ok([
            'total' => $total,
            'page' => $page,
            'limit' => $limit,
            'filter' => $filter,
            'items' => $st->fetchAll(),
        ]);
    }

    public function userDetail(Request $req, array $params): never
    {
        $userId = (int) ($params['id'] ?? 0);
        if ($userId <= 0) {
            Response::error('Invalid user id', 422);
        }

        $pdo = Database::pdo();
        $uSt = $pdo->prepare(
            'SELECT id, name, mobile, email, wallet_balance, referral_code, can_bet, is_active, lang_code, result_alerts, last_login_at, created_at
             FROM users WHERE id = ? LIMIT 1'
        );
        $uSt->execute([$userId]);
        $user = $uSt->fetch();
        if (!$user) {
            Response::error('User not found', 404);
        }
        $user['password'] = null;
        if (Schema::has('users.password_view')) {
            $pSt = $pdo->prepare('SELECT password_view FROM users WHERE id = ?');
            $pSt->execute([$userId]);
            $user['password'] = PasswordVault::read($userId, $pSt->fetchColumn() ?: null);
        }

        $bSt = $pdo->prepare('SELECT * FROM user_bank_accounts WHERE user_id = ? LIMIT 1');
        $bSt->execute([$userId]);
        $bank = $bSt->fetch() ?: null;

        $sumReq = $pdo->prepare(
            'SELECT
               COALESCE(SUM(CASE WHEN type = "deposit" AND status = "approved" THEN amount ELSE 0 END), 0) AS total_deposit,
               COALESCE(SUM(CASE WHEN type = "withdraw" AND status = "approved" THEN amount ELSE 0 END), 0) AS total_withdraw
             FROM wallet_requests WHERE user_id = ?'
        );
        $sumReq->execute([$userId]);
        $wrSum = $sumReq->fetch();

        $sumBid = $pdo->prepare(
            'SELECT
               COALESCE(SUM(CASE WHEN status != "reverted" THEN points ELSE 0 END), 0) AS total_bid,
               COALESCE(SUM(CASE WHEN status = "won" THEN won_amount ELSE 0 END), 0) AS total_winning
             FROM bids WHERE user_id = ?'
        );
        $sumBid->execute([$userId]);
        $bdSum = $sumBid->fetch();

        $sumAdmin = $pdo->prepare(
            'SELECT
               COALESCE(SUM(CASE WHEN direction = "credit" THEN amount ELSE 0 END), 0) AS credit,
               COALESCE(SUM(CASE WHEN direction = "debit" THEN amount ELSE 0 END), 0) AS debit
             FROM wallet_transactions WHERE user_id = ? AND source = "admin"'
        );
        $sumAdmin->execute([$userId]);
        $adSum = $sumAdmin->fetch();

        $acSt = $pdo->prepare(
            'SELECT id, amount, remark, created_at FROM wallet_transactions
             WHERE user_id = ? AND source = "admin" AND direction = "credit"
             ORDER BY id DESC LIMIT 100'
        );
        $acSt->execute([$userId]);

        $adSt = $pdo->prepare(
            'SELECT id, amount, remark, created_at FROM wallet_transactions
             WHERE user_id = ? AND source = "admin" AND direction = "debit"
             ORDER BY id DESC LIMIT 100'
        );
        $adSt->execute([$userId]);

        $depSt = $pdo->prepare(
            'SELECT id, method, amount, status, txn_ref, admin_note, created_at, processed_at
             FROM wallet_requests WHERE user_id = ? AND type = "deposit"
             ORDER BY id DESC LIMIT 100'
        );
        $depSt->execute([$userId]);

        $witSt = $pdo->prepare(
            'SELECT id, method, amount, status, payout_detail, admin_note, created_at, processed_at
             FROM wallet_requests WHERE user_id = ? AND type = "withdraw"
             ORDER BY id DESC LIMIT 100'
        );
        $witSt->execute([$userId]);

        $bidsSt = $pdo->prepare(
            'SELECT b.id, b.bid_date, b.session, b.mode_key, b.number_val, b.points, b.won_amount, b.status, b.created_at,
                    m.name AS market_name
             FROM bids b
             INNER JOIN markets m ON m.id = b.market_id
             WHERE b.user_id = ?
             ORDER BY b.id DESC LIMIT 200'
        );
        $bidsSt->execute([$userId]);
        $bids = $bidsSt->fetchAll();

        $winnings = array_values(array_filter($bids, static fn($b) => ($b['status'] ?? '') === 'won'));

        $txSt = $pdo->prepare(
            'SELECT id, direction, source, amount, balance_before, balance_after, remark, created_at
             FROM wallet_transactions WHERE user_id = ?
             ORDER BY id DESC LIMIT 200'
        );
        $txSt->execute([$userId]);

        Response::ok([
            'user' => $user,
            'bank' => $bank,
            'summary' => [
                'total_deposit' => (float) ($wrSum['total_deposit'] ?? 0),
                'total_withdraw' => (float) ($wrSum['total_withdraw'] ?? 0),
                'total_bid' => (float) ($bdSum['total_bid'] ?? 0),
                'total_winning' => (float) ($bdSum['total_winning'] ?? 0),
                // Kept apart from what the player paid in or took out.
                'admin_credit' => (float) $adSum['credit'],
                'admin_debit' => (float) $adSum['debit'],
            ],
            'admin_credits' => $acSt->fetchAll(),
            'admin_debits' => $adSt->fetchAll(),
            'deposit_requests' => $depSt->fetchAll(),
            'withdraw_requests' => $witSt->fetchAll(),
            'bids' => $bids,
            'winnings' => $winnings,
            'transactions' => $txSt->fetchAll(),
        ]);
    }

    public function changeUserPassword(Request $req, array $params): never
    {
        $userId = (int) ($params['id'] ?? 0);
        $newPass = $req->str('new_password');
        if ($userId <= 0 || strlen($newPass) < 4) {
            Response::error('Valid user id and password (min 4 chars) are required', 422);
        }
        $hash = password_hash($newPass, PASSWORD_BCRYPT);
        $st = Database::pdo()->prepare('UPDATE users SET password_hash = ? WHERE id = ?');
        $st->execute([$hash, $userId]);
        if ($st->rowCount() === 0) {
            Response::error('User not found or password unchanged', 404);
        }
        PasswordVault::save($userId, $newPass);
        Response::ok(null, 'User password updated');
    }

    public function changeAdminPassword(Request $req, array $params, array $admin): never
    {
        $oldPass = $req->str('old_password');
        $newPass = $req->str('new_password');
        $confirm = $req->str('confirm_password');

        if ($oldPass === '' || strlen($newPass) < 4) {
            Response::error('Old password and new password (min 4 chars) are required', 422);
        }
        if ($confirm !== '' && $newPass !== $confirm) {
            Response::error('New password and confirm password do not match', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT password_hash FROM admins WHERE id = ? LIMIT 1');
        $st->execute([(int) $admin['id']]);
        $row = $st->fetch();
        if (!$row || !password_verify($oldPass, (string) $row['password_hash'])) {
            Response::error('Current password is incorrect', 401);
        }

        $hash = password_hash($newPass, PASSWORD_BCRYPT);
        $pdo->prepare('UPDATE admins SET password_hash = ? WHERE id = ?')->execute([$hash, (int) $admin['id']]);
        Response::ok(null, 'Admin password updated successfully');
    }

    public function toggleUser(Request $req, array $params): never
    {
        $userId = (int) ($params['id'] ?? 0);
        $field = $req->str('field'); // 'can_bet' or 'is_active'
        if ($userId <= 0 || !in_array($field, ['can_bet', 'is_active'], true)) {
            Response::error('Invalid user id or toggle field', 422);
        }

        $pdo = Database::pdo();
        $pdo->prepare("UPDATE users SET $field = NOT $field WHERE id = ?")->execute([$userId]);
        $st = $pdo->prepare('SELECT id, can_bet, is_active FROM users WHERE id = ? LIMIT 1');
        $st->execute([$userId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('User not found', 404);
        }
        Response::ok($row, 'User status updated');
    }

    public function adjustBalance(Request $req, array $params): never
    {
        $userId = (int) ($params['id'] ?? 0);
        $direction = strtolower($req->str('direction')); // 'credit' | 'debit'
        $amount = round((float) ($req->body()['amount'] ?? 0), 2);
        $remark = $req->str('remark', 'Admin balance adjustment');

        if ($userId <= 0 || !in_array($direction, ['credit', 'debit'], true) || $amount <= 0) {
            Response::error('Valid user id, direction, and positive amount are required', 422);
        }

        try {
            $after = Database::transaction(
                static function ($tx) use ($userId, $direction, $amount, $remark): float {
                    $after = LedgerService::apply($tx, $userId, $direction, 'admin', $amount, $remark);
                    if ($direction === 'credit') {
                        $rupees = '₹' . rtrim(rtrim(number_format($amount, 2, '.', ''), '0'), '.');
                        self::notifyUser($tx, $userId, 'Money added', "$rupees was added to your wallet.");
                    }
                    return $after;
                }
            );
            Response::ok(['user_id' => $userId, 'wallet_balance' => $after], 'Balance adjusted');
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
    }

    public function listMarkets(Request $req): never
    {
        $now = MarketScheduleHelper::now();
        $today = $now->format('Y-m-d');
        $yesterday = $now->modify('-1 day')->format('Y-m-d');

        $pdo = Database::pdo();
        $rows = $pdo->query('SELECT * FROM markets ORDER BY open_time ASC, sort_order ASC, id ASC')->fetchAll();
        $category = self::category($req->query('category'));
        $rows = array_values(array_filter(
            $rows,
            static fn(array $m): bool => $category === 'main'
                ? MarketScheduleHelper::isListed($m)
                : ($m['category'] ?? 'main') === $category && empty($m['deleted_at'])
        ));
        $rSt = $pdo->prepare('SELECT market_id, result_date, open_panna, open_digit, close_digit, close_panna FROM market_results WHERE result_date IN (?, ?)');
        $rSt->execute([$today, $yesterday]);
        $resultMap = [];
        foreach ($rSt->fetchAll() as $res) {
            $resultMap[$res['market_id'] . ':' . $res['result_date']] = $res;
        }

        foreach ($rows as &$row) {
            $pre = MarketScheduleHelper::status($row, null, $now);
            $resRow = $resultMap[$row['id'] . ':' . $pre['draw_date']] ?? null;
            $status = MarketScheduleHelper::status($row, $resRow, $now);
            $op = $resRow['open_panna'] ?? '***';
            $od = $resRow['open_digit'] ?? '*';
            $cd = $resRow['close_digit'] ?? '*';
            $cp = $resRow['close_panna'] ?? '***';
            $row['result_display'] = "$op - $od$cd - $cp";
            if ($category !== 'main') {
                $row['result_display'] = SideGames::display($category, $resultMap[$row['id'] . ':' . $today] ?? null);
            }
            $row['is_open_for_betting'] = $status['is_open_for_betting'];
            $row['status_label'] = $status['status_label'];
            $row['name_hindi'] = ($row['name_hindi'] ?? '') ?: HindiNames::for((string) $row['name']);
        }
        unset($row);

        Response::ok($rows);
    }

    public function saveMarket(Request $req): never
    {
        $body = $req->body();
        $id = (int) ($body['id'] ?? 0);
        $name = strtoupper($req->str('name'));
        $openTime = $req->str('open_time');
        $closeTime = $req->str('close_time');
        $isActive = isset($body['is_active']) ? ((bool) $body['is_active'] ? 1 : 0) : 1;
        $hindi = $req->str('name_hindi');

        if ($name === '' || $openTime === '' || $closeTime === '') {
            Response::error('name, open_time, and close_time are required', 422);
        }

        if (mb_strlen($name) > 80 || mb_strlen($hindi) > 120) {
            Response::error('Game name is too long', 422);
        }

        $pdo = Database::pdo();
        $more = Schema::hasGameColumns();
        $category = self::category($req->str('category'));
        if ($category !== 'main' && !$more) {
            Response::error('The database could not be updated for this game type', 500);
        }

        // Names are unique, and a deleted game keeps its row for old bids, so adding it again brings it back.
        $dup = $pdo->prepare('SELECT * FROM markets WHERE name = ? AND id != ? LIMIT 1');
        $dup->execute([$name, $id]);
        $same = $dup->fetch();
        if ($same) {
            if ($id > 0 || empty($same['deleted_at'])) {
                Response::error('A game with this name already exists', 422);
            }
            $id = (int) $same['id'];
            $pdo->prepare('UPDATE markets SET deleted_at = NULL, betting_on = 1 WHERE id = ?')->execute([$id]);
        }

        $isNew = $id === 0;
        if ($id > 0) {
            $pdo->prepare('UPDATE markets SET name = ?, open_time = ?, close_time = ?, is_active = ? WHERE id = ?')
                ->execute([$name, $openTime, $closeTime, $isActive, $id]);
        } else {
            // Games are listed by opening time; sort_order only separates equal times.
            $pdo->prepare(
                'INSERT INTO markets (name, open_time, close_time, is_active, sort_order)
                 SELECT ?, ?, ?, ?, COALESCE(MAX(sort_order), 0) + 1 FROM markets'
            )->execute([$name, $openTime, $closeTime, $isActive]);
            $id = (int) $pdo->lastInsertId();
        }
        if ($more) {
            // is_custom lists a game whose name is not one the live results know.
            $set = ['is_custom' => 1];
            if ($isNew || $same) {
                $set['category'] = $category;
            }
            foreach (['open_saturday', 'open_sunday'] as $day) {
                if (isset($body[$day])) {
                    $set[$day] = $body[$day] ? 1 : 0;
                }
            }
            $pdo->prepare('UPDATE markets SET ' . implode(' = ?, ', array_keys($set)) . ' = ? WHERE id = ?')
                ->execute([...array_values($set), $id]);
        }
        if (isset($body['name_hindi']) && Schema::has('markets.name_hindi')) {
            $pdo->prepare('UPDATE markets SET name_hindi = ? WHERE id = ?')->execute([$hindi !== '' ? $hindi : null, $id]);
        }
        Response::ok(['id' => $id], 'Game saved');
    }

    public function results(Request $req): never
    {
        $date = $req->query('date', date('Y-m-d'));
        $st = Database::pdo()->prepare(
            'SELECT m.*, r.*, m.name AS market_name
             FROM market_results r
             INNER JOIN markets m ON m.id = r.market_id
             WHERE r.result_date = ?
             ORDER BY r.id DESC'
        );
        $st->execute([$date]);
        $category = self::category($req->query('category'));
        Response::ok(array_values(array_filter(
            $st->fetchAll(),
            static fn(array $r): bool => ($r['category'] ?? 'main') === $category
        )));
    }

    public function declareResult(Request $req): never
    {
        $body = $req->body();
        $marketId = (int) ($body['market_id'] ?? 0);
        $resultDate = $req->str('result_date', date('Y-m-d'));
        $session = strtolower($req->str('session')); // 'open' | 'close'
        $panna = $req->str('panna');
        $preview = (bool) ($body['preview'] ?? false);

        if ($marketId <= 0 || !in_array($session, ['open', 'close'], true)) {
            Response::error('Valid market_id and session (open/close) are required', 422);
        }
        if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $resultDate)) {
            Response::error('result_date must be YYYY-MM-DD', 422);
        }

        $digit = GameSettlementHelper::digitFromPanna($panna);
        if ($digit === null) {
            Response::error('Panna must be a 3-digit number', 422);
        }

        try {
            $summary = Database::transaction(
                fn($tx) => GameSettlementHelper::applyResultAndSettle($tx, $marketId, $resultDate, $session, $panna, $preview)
            );

            Response::ok($summary, $preview ? 'Winning preview generated' : 'Result declared and winners credited');
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
    }

    public function revertBids(Request $req): never
    {
        $marketId = (int) ($req->body()['market_id'] ?? 0);
        $resultDate = $req->str('result_date', date('Y-m-d'));
        $session = strtolower($req->str('session', 'open'));

        // "all" returns the money of every bid and leaves the declared result as it is.
        if ($marketId <= 0 || !in_array($session, ['open', 'close', 'all'], true)) {
            Response::error('Valid market_id and session are required', 422);
        }

        try {
            $count = Database::transaction(function ($tx) use ($marketId, $resultDate, $session): int {
                // Lock result row and prevent reverting Open while Close is still declared
                $rSt = $tx->prepare('SELECT open_panna, close_panna FROM market_results WHERE market_id = ? AND result_date = ? FOR UPDATE');
                $rSt->execute([$marketId, $resultDate]);
                $resRow = $rSt->fetch();
                if ($session === 'open' && !empty($resRow['close_panna'])) {
                    throw new \RuntimeException('Close result is already declared. Please revert Close first before reverting Open.');
                }

                $jodiSangam = '"jodi","jodi_bulk","red_jodi","jodi_family","half_sangam","full_sangam"';
                if ($session === 'all') {
                    $cond = '1 = 1';
                } elseif ($session === 'close') {
                    $cond = "(session = 'close' OR mode_key IN ($jodiSangam))";
                } else {
                    $cond = "(session = 'open' AND mode_key NOT IN ($jodiSangam))";
                }

                $count = GameSettlementHelper::refundBids($tx, $marketId, $resultDate, $cond);

                if ($session === 'open') {
                    $tx->prepare('UPDATE market_results SET open_panna = NULL, open_digit = NULL, open_declared_at = NULL WHERE market_id = ? AND result_date = ?')
                        ->execute([$marketId, $resultDate]);
                } elseif ($session === 'close') {
                    $tx->prepare('UPDATE market_results SET close_panna = NULL, close_digit = NULL, close_declared_at = NULL WHERE market_id = ? AND result_date = ?')
                        ->execute([$marketId, $resultDate]);
                }

                return $count;
            });

            Response::ok(['reverted_count' => $count], 'Bids reverted and points refunded');
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
    }

    public function walletRequests(Request $req): never
    {
        $type = $req->query('type');
        $status = $req->query('status');
        $date = $req->query('date');
        $mode = strtolower($req->query('mode'));
        $day = preg_match('/^\d{4}-\d{2}-\d{2}$/D', $date) ? $date : '';
        if ($type === 'deposit' && $mode === 'manual') {
            // Added by an admin, so there is no request behind them.
            $st = Database::pdo()->prepare(
                'SELECT t.id, t.user_id, t.amount, t.remark, t.created_at, "approved" AS status,
                        u.name AS user_name, u.mobile
                 FROM wallet_transactions t
                 INNER JOIN users u ON u.id = t.user_id
                 WHERE t.source = "admin" AND t.direction = "credit"' . ($day !== '' ? ' AND DATE(t.created_at) = ?' : '') . '
                 ORDER BY t.id DESC LIMIT 200'
            );
            $st->execute($day !== '' ? [$day] : []);
            Response::ok($st->fetchAll());
        }
        $sql = 'SELECT w.*, u.name AS user_name, u.mobile
                FROM wallet_requests w
                INNER JOIN users u ON u.id = w.user_id
                WHERE 1=1';
        $args = [];

        if (in_array($type, ['deposit', 'withdraw'], true)) {
            $sql .= ' AND w.type = ?';
            $args[] = $type;
        }
        if (in_array($status, ['pending', 'approved', 'rejected'], true)) {
            $sql .= ' AND w.status = ?';
            $args[] = $status;
        }
        if ($day !== '') {
            $sql .= ' AND DATE(w.created_at) = ?';
            $args[] = $day;
        }
        $sql .= ' ORDER BY w.id DESC LIMIT 200';

        $st = Database::pdo()->prepare($sql);
        $st->execute($args);
        Response::ok($st->fetchAll());
    }

    public function winningPrediction(Request $req): never
    {
        $date = $req->query('date', date('Y-m-d'));
        $marketId = $req->queryInt('market_id', 0);
        $session = strtolower($req->query('session', 'open'));
        $openPanna = $req->query('open_panna');
        $closePanna = $req->query('close_panna');

        $pdo = Database::pdo();
        $gSt = $pdo->prepare('SELECT * FROM markets WHERE id = ?');
        $gSt->execute([$marketId]);
        $category = (string) (($gSt->fetch() ?: [])['category'] ?? 'main');
        $jodi = $req->query('jodi');
        if ($category === 'gali') {
            if (!preg_match('/^\d{2}$/D', $jodi)) {
                Response::error('jodi is required', 422);
            }
            [$openPanna, $closePanna, $openDigit, $closeDigit] = ['-', '', $jodi[0], $jodi[1]];
            $session = 'full';
        } else {
            if ($marketId <= 0 || !in_array($session, ['open', 'close'], true)) {
                Response::error('market_id and session (open/close) are required', 422);
            }

            $openDigit = GameSettlementHelper::digitFromPanna($openPanna);
            $closeDigit = GameSettlementHelper::digitFromPanna($closePanna);
            if ($openDigit === null) {
                Response::error('Valid 3-digit open_panna is required', 422);
            }
            if ($session === 'close' && $closeDigit === null) {
                Response::error('Valid 3-digit close_panna is required for close prediction', 422);
            }
        }

        $multipliers = GameSettlementHelper::multipliers($pdo, $category);

        $bSt = $pdo->prepare(
            'SELECT b.*, u.name AS user_name, u.mobile
             FROM bids b
             INNER JOIN users u ON u.id = b.user_id
             WHERE b.market_id = ? AND b.bid_date = ? AND b.status != "reverted"'
        );
        $bSt->execute([$marketId, $date]);
        $allBids = $bSt->fetchAll();

        $simResult = [
            'open_panna' => $openPanna,
            'open_digit' => $openDigit,
            'close_panna' => $closePanna !== '' ? $closePanna : null,
            'close_digit' => $closeDigit,
        ];

        $winners = [];
        $totalBid = 0.0;
        $totalWin = 0.0;
        foreach ($allBids as $bid) {
            if ($category !== 'gali') {
                $sessionSpecific = !in_array(
                    $bid['mode_key'],
                    ['jodi', 'jodi_bulk', 'red_jodi', 'jodi_family', 'half_sangam', 'full_sangam'],
                    true
                );
                if ($sessionSpecific ? $bid['session'] !== $session : $session !== 'close') {
                    continue;
                }
            }
            $pts = (float) $bid['points'];
            $totalBid += $pts;
            $wins = $category === 'gali'
                ? SideGames::winsJodi((string) $bid['mode_key'], (string) $bid['number_val'], $jodi)
                : GameSettlementHelper::isWinningBid($bid, $simResult, $session);
            if ($wins) {
                $won = round($pts * ($multipliers[$bid['mode_key']] ?? 1.0), 2);
                $totalWin += $won;
                $winners[] = [
                    'bid_id' => (int) $bid['id'],
                    'date' => $bid['bid_date'],
                    'user_name' => $bid['user_name'],
                    'mobile' => $bid['mobile'],
                    'mode_key' => $bid['mode_key'],
                    'session' => $bid['session'],
                    'open_panna' => $openPanna,
                    'open_digit' => $openDigit,
                    'close_digit' => $closeDigit ?? '-',
                    'close_panna' => $closePanna !== '' ? $closePanna : '-',
                    'points' => $pts,
                    'won_amount' => $won,
                ];
            }
        }

        Response::ok([
            'total_bid_amount' => round($totalBid, 2),
            'total_winning_amount' => round($totalWin, 2),
            'items' => $winners,
        ]);
    }

    public function processWalletRequest(Request $req, array $params): never
    {
        $reqId = (int) ($params['id'] ?? 0);
        $action = strtolower($req->str('action')); // 'approve' | 'reject'
        $note = $req->str('admin_note');

        if ($reqId <= 0 || !in_array($action, ['approve', 'reject'], true)) {
            Response::error('Valid request id and action (approve/reject) are required', 422);
        }

        try {
            $newStatus = $action === 'approve' ? 'approved' : 'rejected';
            Database::transaction(function ($tx) use ($reqId, $action, $newStatus, $note): void {
                $st = $tx->prepare('SELECT * FROM wallet_requests WHERE id = ? FOR UPDATE');
                $st->execute([$reqId]);
                $wr = $st->fetch();
                if (!$wr) {
                    throw new \RuntimeException('Wallet request not found');
                }
                if ($wr['status'] !== 'pending') {
                    throw new \RuntimeException('Request already processed');
                }

                $uid = (int) $wr['user_id'];
                $amt = (float) $wr['amount'];

                if ($wr['type'] === 'deposit' && $action === 'approve') {
                    LedgerService::apply($tx, $uid, 'credit', 'deposit', $amt, "Deposit approved #$reqId", $reqId);
                } elseif ($wr['type'] === 'withdraw' && $action === 'reject') {
                    LedgerService::apply($tx, $uid, 'credit', 'withdraw_refund', $amt, "Withdraw rejected refund #$reqId", $reqId);
                }

                $tx->prepare('UPDATE wallet_requests SET status = ?, admin_note = ?, processed_at = NOW() WHERE id = ?')
                    ->execute([$newStatus, $note !== '' ? $note : null, $reqId]);
                $what = $wr['type'] === 'deposit' ? 'Deposit' : 'Withdrawal';
                $rupees = '₹' . rtrim(rtrim(number_format($amt, 2, '.', ''), '0'), '.');
                $refund = $wr['type'] === 'withdraw' && $action === 'reject' ? ' The amount is back in your wallet.' : '';
                self::notifyUser($tx, $uid, "$what $newStatus", "Your $what of $rupees is $newStatus.$refund");
            });

            Response::ok(['id' => $reqId, 'status' => $newStatus], "Request $newStatus");
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
    }

    public function bidReport(Request $req): never
    {
        $date = $req->query('date', date('Y-m-d'));
        $marketId = $req->queryInt('market_id', 0);
        $status = $req->query('status');
        $modeKey = $req->query('mode_key');
        $session = strtolower($req->query('session'));

        $sql = 'SELECT b.*, u.name AS user_name, u.mobile, m.name AS market_name
                FROM bids b
                INNER JOIN users u ON u.id = b.user_id
                INNER JOIN markets m ON m.id = b.market_id
                WHERE b.bid_date = ?';
        $args = [$date];
        if ($marketId > 0) {
            $sql .= ' AND b.market_id = ?';
            $args[] = $marketId;
        }
        if (in_array($status, ['pending', 'won', 'lost', 'reverted'], true)) {
            $sql .= ' AND b.status = ?';
            $args[] = $status;
        }
        if ($modeKey !== '' && $modeKey !== 'all') {
            $sql .= ' AND b.mode_key = ?';
            $args[] = $modeKey;
        }
        if (in_array($session, ['open', 'close', 'full'], true)) {
            $sql .= ' AND b.session = ?';
            $args[] = $session;
        }
        if (Schema::has('markets.category')) {
            $sql .= ' AND m.category = ?';
            $args[] = self::category($req->query('category'));
        }
        $sql .= ' ORDER BY b.id DESC LIMIT 300';

        $st = Database::pdo()->prepare($sql);
        $st->execute($args);
        Response::ok($st->fetchAll());
    }

    /** Every settings group for the admin forms; the results API config has its own endpoint. */
    public function settings(Request $req): never
    {
        $all = Settings::all();
        unset($all['satta_api']);
        Response::ok($all);
    }

    public function updateSetting(Request $req): never
    {
        $key = $req->str('setting_key');
        $value = $req->body()['value'] ?? null;
        if ($key === '' || !is_array($value)) {
            Response::error('setting_key and value object are required', 422);
        }
        if ($key === 'main') {
            $names = ['deposit' => 'deposite', 'withdraw' => 'withdrawal', 'transfer' => 'transfer', 'bid' => 'bid amount'];
            foreach ($names as $field => $name) {
                $min = Settings::number($value, "min_$field");
                $max = Settings::number($value, "max_$field");
                if ($min < 0 || $max < 0 || ($max > 0 && $max < $min)) {
                    Response::error("Maximum $name must not be less than the minimum", 422);
                }
            }
        }

        Settings::save($key, $value);

        Response::ok(null, 'Settings saved');
    }

    public function sendNotification(Request $req): never
    {
        $title = $req->str('title');
        $body = $req->str('body'); // a notice may be a title alone
        $userId = (int) ($req->body()['user_id'] ?? 0);
        if ($title === '' || mb_strlen($title) > 140) {
            Response::error('Title is required, up to 140 letters', 422);
        }

        $pdo = Database::pdo();
        if ($userId > 0) {
            $uSt = $pdo->prepare('SELECT 1 FROM users WHERE id = ?');
            $uSt->execute([$userId]);
            if (!$uSt->fetchColumn()) {
                Response::error('User not found', 404);
            }
        }
        $pdo->prepare('INSERT INTO notifications (user_id, title, body) VALUES (?, ?, ?)')
            ->execute([$userId > 0 ? $userId : null, $title, $body]);
        Response::ok(['id' => (int) $pdo->lastInsertId()], 'Notification sent', 201);
    }

    public function deleteNotification(Request $req, array $params): never
    {
        $st = Database::pdo()->prepare('DELETE FROM notifications WHERE id = ?');
        $st->execute([(int) ($params['id'] ?? 0)]);
        if ($st->rowCount() === 0) {
            Response::error('Notification not found', 404);
        }
        Response::ok(null, 'Notification deleted');
    }

    /** Shows on the Notifications page of that player's app. */
    private static function notifyUser(PDO $tx, int $userId, string $title, string $body): void
    {
        $tx->prepare('INSERT INTO notifications (user_id, title, body) VALUES (?, ?, ?)')->execute([$userId, $title, $body]);
    }

    /** The given YYYY-MM-DD day, or today. */
    private static function day(string $value): string
    {
        return preg_match('/^\d{4}-\d{2}-\d{2}$/D', $value) ? $value : date('Y-m-d');
    }

    private static function category(string $value): string
    {
        return in_array($value, ['starline', 'gali'], true) ? $value : 'main';
    }

    public function sattaSyncStatus(Request $req): never
    {
        $cfg = SattaSyncService::getConfig();
        $totalMarkets = (int) Database::pdo()->query('SELECT COUNT(*) FROM markets')->fetchColumn();
        $activeMarkets = (int) Database::pdo()->query('SELECT COUNT(*) FROM markets WHERE is_active = 1')->fetchColumn();

        Response::ok([
            'config' => $cfg,
            'total_markets' => $totalMarkets,
            'active_markets' => $activeMarkets,
            'cron_command' => '* * * * * /usr/bin/php /var/www/sara777/api/cron/sync_results.php >> /var/log/sara777_sync.log 2>&1',
        ]);
    }

    public function sattaSyncConfig(Request $req): never
    {
        $body = $req->body();
        $update = [];
        foreach (['endpoint', 'api_key', 'domain_key', 'domain'] as $field) {
            if (isset($body[$field]) && is_string($body[$field])) {
                $update[$field] = trim($body[$field]);
            }
        }
        if (array_key_exists('auto_sync', $body)) {
            $update['auto_sync'] = (bool) $body['auto_sync'];
        }
        SattaSyncService::saveConfig($update);
        Response::ok(SattaSyncService::getConfig(), 'Satta API configuration saved');
    }

    public function sattaSyncRun(Request $req): never
    {
        try {
            $summary = SattaSyncService::sync(true);
            Response::ok($summary, 'Live results synced successfully');
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 502);
        }
    }
}
