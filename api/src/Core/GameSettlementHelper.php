<?php
declare(strict_types=1);

namespace App\Core;

use PDO;
use RuntimeException;

/**
 * Helper for Panna -> Digit calculation and winning bid evaluation.
 */
final class GameSettlementHelper
{
    private const JODI_SANGAM_MODES = ['jodi', 'jodi_bulk', 'red_jodi', 'jodi_family', 'half_sangam', 'full_sangam'];

    /**
     * Atomically stores result panna/digit and settles all pending bids for a session.
     * Must be called inside an open DB transaction.
     *
     * @return array<string, mixed>
     */
    public static function applyResultAndSettle(
        PDO $tx,
        int $marketId,
        string $resultDate,
        string $session,
        string $panna,
        bool $preview = false
    ): array {
        $digit = self::digitFromPanna($panna);
        if ($digit === null) {
            throw new RuntimeException('Panna must be a 3-digit number');
        }
        if (!in_array($session, ['open', 'close'], true)) {
            throw new RuntimeException('Session must be open or close');
        }

        $rSt = $tx->prepare('SELECT * FROM market_results WHERE market_id = ? AND result_date = ? FOR UPDATE');
        $rSt->execute([$marketId, $resultDate]);
        $existing = $rSt->fetch() ?: [
            'market_id' => $marketId,
            'result_date' => $resultDate,
            'open_panna' => null,
            'open_digit' => null,
            'close_digit' => null,
            'close_panna' => null,
        ];

        // Prevent accidental double-declaration / race-condition overwrite
        if (!$preview) {
            if ($session === 'open' && !empty($existing['open_panna'])) {
                throw new RuntimeException(
                    "Open result is already declared ({$existing['open_panna']}-{$existing['open_digit']}). Revert Open first to re-declare."
                );
            }
            if ($session === 'close') {
                if (empty($existing['open_panna']) || $existing['open_digit'] === null) {
                    throw new RuntimeException(
                        'Cannot declare Close result before Open result is declared.'
                    );
                }
                if (!empty($existing['close_panna'])) {
                    throw new RuntimeException(
                        "Close result is already declared ({$existing['close_digit']}-{$existing['close_panna']}). Revert Close first to re-declare."
                    );
                }
            }
        }

        if ($session === 'open') {
            $existing['open_panna'] = $panna;
            $existing['open_digit'] = $digit;
        } else {
            $existing['close_panna'] = $panna;
            $existing['close_digit'] = $digit;
        }

        $rateRows = $tx->query('SELECT mode_key, base_amount, payout_amount FROM game_rates')->fetchAll();
        $multipliers = [];
        foreach ($rateRows as $r) {
            $base = max(1.0, (float) $r['base_amount']);
            $multipliers[$r['mode_key']] = (float) $r['payout_amount'] / $base;
        }

        $bSt = $tx->prepare(
            'SELECT b.*, u.name AS user_name, u.mobile
             FROM bids b
             INNER JOIN users u ON u.id = b.user_id
             WHERE b.market_id = ? AND b.bid_date = ? AND b.status = "pending"
             FOR UPDATE'
        );
        $bSt->execute([$marketId, $resultDate]);
        $pendingBids = $bSt->fetchAll();

        $winners = [];
        $totalBidAmt = 0.0;
        $totalWinAmt = 0.0;
        $loserIds = [];

        foreach ($pendingBids as $bid) {
            $isSessionSpecific = !in_array($bid['mode_key'], self::JODI_SANGAM_MODES, true);
            if ($isSessionSpecific && $bid['session'] !== $session) {
                continue;
            }
            if (!$isSessionSpecific && $session !== 'close') {
                continue;
            }

            $pts = (float) $bid['points'];
            $totalBidAmt += $pts;

            if (self::isWinningBid($bid, $existing, $session)) {
                $mult = $multipliers[$bid['mode_key']] ?? 1.0;
                $won = round($pts * $mult, 2);
                $totalWinAmt += $won;
                $winners[] = [
                    'bid_id' => (int) $bid['id'],
                    'user_id' => (int) $bid['user_id'],
                    'user_name' => $bid['user_name'],
                    'mobile' => $bid['mobile'],
                    'mode_key' => $bid['mode_key'],
                    'number_val' => $bid['number_val'],
                    'points' => $pts,
                    'won_amount' => $won,
                ];
            } else {
                $loserIds[] = (int) $bid['id'];
            }
        }

        if ($preview) {
            return [
                'preview' => true,
                'digit' => $digit,
                'total_bid_amount' => round($totalBidAmt, 2),
                'total_winning_amount' => round($totalWinAmt, 2),
                'winners' => $winners,
            ];
        }

        if ($session === 'open') {
            $tx->prepare(
                'INSERT INTO market_results (market_id, result_date, open_panna, open_digit, open_declared_at)
                 VALUES (?, ?, ?, ?, NOW())
                 ON DUPLICATE KEY UPDATE open_panna = VALUES(open_panna), open_digit = VALUES(open_digit), open_declared_at = NOW()'
            )->execute([$marketId, $resultDate, $panna, $digit]);
        } else {
            $tx->prepare(
                'INSERT INTO market_results (market_id, result_date, close_panna, close_digit, close_declared_at)
                 VALUES (?, ?, ?, ?, NOW())
                 ON DUPLICATE KEY UPDATE close_panna = VALUES(close_panna), close_digit = VALUES(close_digit), close_declared_at = NOW()'
            )->execute([$marketId, $resultDate, $panna, $digit]);
        }

        $updWin = $tx->prepare('UPDATE bids SET status = "won", won_amount = ? WHERE id = ?');
        foreach ($winners as $w) {
            $updWin->execute([$w['won_amount'], $w['bid_id']]);
            LedgerService::apply(
                $tx,
                $w['user_id'],
                'credit',
                'win',
                $w['won_amount'],
                "Winning payout for bid #{$w['bid_id']}",
                $w['bid_id']
            );
        }

        if (count($loserIds) > 0) {
            $placeholders = implode(',', array_fill(0, count($loserIds), '?'));
            $tx->prepare("UPDATE bids SET status = 'lost' WHERE id IN ($placeholders)")->execute($loserIds);
        }

        return [
            'preview' => false,
            'digit' => $digit,
            'winners_count' => count($winners),
            'losers_count' => count($loserIds),
            'total_winning_amount' => round($totalWinAmt, 2),
        ];
    }
    public static function digitFromPanna(string $panna): ?string
    {
        if (!preg_match('/^\d{3}$/', $panna)) {
            return null;
        }
        $sum = (int) $panna[0] + (int) $panna[1] + (int) $panna[2];
        return (string) ($sum % 10);
    }

    /**
     * Checks whether a bid matches the declared result for the requested session.
     *
     * @param array<string, mixed> $bid
     * @param array<string, mixed> $resultRow
     */
    public static function isWinningBid(array $bid, array $resultRow, string $declaredSession): bool
    {
        $mode = (string) $bid['mode_key'];
        $num = (string) $bid['number_val'];
        $bidSession = (string) $bid['session'];

        $openPanna = $resultRow['open_panna'] ?? null;
        $openDigit = $resultRow['open_digit'] ?? null;
        $closeDigit = $resultRow['close_digit'] ?? null;
        $closePanna = $resultRow['close_panna'] ?? null;

        // Jodi & Sangam settle when close result completes
        if (in_array($mode, ['jodi', 'jodi_bulk', 'red_jodi', 'jodi_family'], true)) {
            return $declaredSession === 'close'
                && $openDigit !== null
                && $closeDigit !== null
                && $num === ($openDigit . $closeDigit);
        }

        if ($mode === 'full_sangam') {
            return $declaredSession === 'close'
                && $openPanna !== null
                && $closePanna !== null
                && preg_replace('/\s+/', '', $num) === ($openPanna . '-' . $closePanna);
        }

        if ($mode === 'half_sangam') {
            if ($declaredSession !== 'close' || $openPanna === null || $closePanna === null) {
                return false;
            }
            $clean = preg_replace('/\s+/', '', $num);
            return $clean === ($openPanna . '-' . $closeDigit)
                || $clean === ($openDigit . '-' . $closePanna);
        }

        // Session-specific modes (Single Digit, Pana, Motor, SP DP TP, Family Pana)
        if ($bidSession !== $declaredSession) {
            return false;
        }
        $targetDigit = $declaredSession === 'open' ? $openDigit : $closeDigit;
        $targetPanna = $declaredSession === 'open' ? $openPanna : $closePanna;

        if (in_array($mode, ['single_digits', 'single_digits_bulk'], true)) {
            return $targetDigit !== null && $num === $targetDigit;
        }

        if ($mode === 'two_digit_pana' && $targetPanna !== null) {
            return strlen($num) === 2 && str_contains($targetPanna, $num);
        }

        return $targetPanna !== null && $num === $targetPanna;
    }
}
