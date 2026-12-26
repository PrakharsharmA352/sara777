<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\LedgerService;
use App\Core\MarketScheduleHelper;
use App\Core\Request;
use App\Core\Response;
use Throwable;

final class BidController
{
    public function placeBids(Request $req, array $params, array $user): never
    {
        if ((int) $user['can_bet'] !== 1) {
            Response::error('Betting is currently disabled for your account', 403);
        }

        $body = $req->body();
        $marketId = (int) ($body['market_id'] ?? 0);
        $bids = $body['bids'] ?? null;

        if ($marketId <= 0 || !is_array($bids) || count($bids) === 0) {
            Response::error('market_id and at least one bid are required', 422);
        }

        $pdo = Database::pdo();
        $mSt = $pdo->prepare('SELECT id, name, open_time, close_time, is_active FROM markets WHERE id = ? LIMIT 1');
        $mSt->execute([$marketId]);
        $market = $mSt->fetch();
        if (!$market || (int) $market['is_active'] !== 1) {
            Response::error('Market not found or inactive', 404);
        }

        $now = MarketScheduleHelper::now();
        $preStatus = MarketScheduleHelper::status($market, null, $now);
        $rSt = $pdo->prepare('SELECT open_panna, close_panna FROM market_results WHERE market_id = ? AND result_date = ? LIMIT 1');
        $rSt->execute([$marketId, $preStatus['draw_date']]);
        $resRow = $rSt->fetch() ?: null;
        $status = MarketScheduleHelper::status($market, $resRow, $now);

        if (!$status['is_open_for_betting']) {
            Response::error("{$market['name']} is currently closed for betting", 422);
        }

        $rateRows = $pdo->query('SELECT mode_key, min_bid FROM game_rates')->fetchAll();
        $rates = [];
        foreach ($rateRows as $r) {
            $rates[$r['mode_key']] = (float) $r['min_bid'];
        }

        $jodiSangamModes = ['jodi', 'jodi_bulk', 'red_jodi', 'jodi_family', 'half_sangam', 'full_sangam'];
        $cleanBids = [];
        $totalPoints = 0.0;
        foreach ($bids as $b) {
            if (!is_array($b)) {
                Response::error('Invalid bid item format', 422);
            }
            $modeKey = trim((string) ($b['mode_key'] ?? ''));
            $session = strtolower(trim((string) ($b['session'] ?? 'open')));
            $numberVal = trim((string) ($b['number_val'] ?? ''));
            $rawPts = $b['points'] ?? 0;
            if (!is_numeric($rawPts)) {
                Response::error('Invalid bid points value', 422);
            }
            $points = round((float) $rawPts, 2);

            if (!isset($rates[$modeKey])) {
                Response::error("Unknown game mode: $modeKey", 422);
            }
            if (in_array($modeKey, $jodiSangamModes, true)) {
                $session = 'full';
            } elseif (!in_array($session, ['open', 'close'], true)) {
                Response::error("Invalid session: $session for $modeKey", 422);
            }
            if (($session === 'open' || $session === 'full') && !$status['open_session_open']) {
                Response::error("Open session is closed for {$market['name']}. Only Close session betting is open.", 422);
            }
            if ($session === 'close' && !$status['close_session_open']) {
                Response::error("Close session is closed for {$market['name']}", 422);
            }
            if ($numberVal === '' || strlen($numberVal) > 20) {
                Response::error('Invalid digit or pana value', 422);
            }
            if (!is_finite($points) || $points <= 0 || $points < $rates[$modeKey]) {
                Response::error("Minimum bid for $modeKey is {$rates[$modeKey]}", 422);
            }

            $totalPoints += $points;
            $cleanBids[] = [
                'mode_key' => $modeKey,
                'session' => $session,
                'number_val' => $numberVal,
                'points' => $points,
            ];
        }

        $today = $status['draw_date'];
        $totalPoints = round($totalPoints, 2);
        if (!is_finite($totalPoints) || $totalPoints <= 0) {
            Response::error('Invalid total bid amount', 422);
        }

        try {
            $balanceAfter = Database::transaction(function ($tx) use ($user, $marketId, $market, $today, $cleanBids, $totalPoints): float {
                // Re-verify user status inside transaction under lock
                $uSt = $tx->prepare('SELECT is_active, can_bet FROM users WHERE id = ? FOR UPDATE');
                $uSt->execute([(int) $user['id']]);
                $freshUser = $uSt->fetch();
                if (!$freshUser || (int) $freshUser['is_active'] !== 1) {
                    throw new \RuntimeException('Your account has been suspended');
                }
                if ((int) $freshUser['can_bet'] !== 1) {
                    throw new \RuntimeException('Betting is currently disabled for your account');
                }

                // Re-verify market result & schedule inside transaction to prevent post-result race conditions
                $txNow = MarketScheduleHelper::now();
                $rLock = $tx->prepare('SELECT open_panna, close_panna FROM market_results WHERE market_id = ? AND result_date = ? FOR UPDATE');
                $rLock->execute([$marketId, $today]);
                $freshRes = $rLock->fetch() ?: null;
                $freshStatus = MarketScheduleHelper::status($market, $freshRes, $txNow);

                foreach ($cleanBids as $cb) {
                    if (($cb['session'] === 'open' || $cb['session'] === 'full') && !$freshStatus['open_session_open']) {
                        throw new \RuntimeException("Open session just closed for {$market['name']}. Please refresh.");
                    }
                    if ($cb['session'] === 'close' && !$freshStatus['close_session_open']) {
                        throw new \RuntimeException("Close session just closed for {$market['name']}. Please refresh.");
                    }
                }

                $after = LedgerService::apply(
                    $tx,
                    (int) $user['id'],
                    'debit',
                    'bid',
                    $totalPoints,
                    'Bid placed on ' . $market['name']
                );

                $ins = $tx->prepare(
                    'INSERT INTO bids (user_id, market_id, bid_date, session, mode_key, number_val, points)
                     VALUES (?, ?, ?, ?, ?, ?, ?)'
                );
                foreach ($cleanBids as $cb) {
                    $ins->execute([
                        (int) $user['id'],
                        $marketId,
                        $today,
                        $cb['session'],
                        $cb['mode_key'],
                        $cb['number_val'],
                        $cb['points'],
                    ]);
                }

                return $after;
            });

            Response::ok([
                'bids_count' => count($cleanBids),
                'total_points' => $totalPoints,
                'wallet_balance' => $balanceAfter,
            ], 'Bids submitted successfully', 201);
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
    }

    public function history(Request $req, array $params, array $user): never
    {
        $status = $req->query('status');
        $sql = 'SELECT b.id, b.market_id, m.name AS market_name, b.bid_date, b.session,
                       b.mode_key, b.number_val, b.points, b.won_amount, b.status, b.created_at
                FROM bids b
                INNER JOIN markets m ON m.id = b.market_id
                WHERE b.user_id = ?';
        $args = [(int) $user['id']];

        if (in_array($status, ['pending', 'won', 'lost', 'reverted'], true)) {
            $sql .= ' AND b.status = ?';
            $args[] = $status;
        }
        $sql .= ' ORDER BY b.id DESC LIMIT 100';

        $st = Database::pdo()->prepare($sql);
        $st->execute($args);
        Response::ok($st->fetchAll());
    }
}
