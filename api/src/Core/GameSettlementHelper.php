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
        $category = self::category($tx, $marketId);
        if ($category === 'gali' || ($category === 'starline' && $session !== 'open')) {
            throw new RuntimeException('This game does not have that result');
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

        $outcome = static function (array $bid) use ($existing, $session): ?bool {
            $sessionSpecific = !in_array($bid['mode_key'], self::JODI_SANGAM_MODES, true);
            if ($sessionSpecific ? $bid['session'] !== $session : $session !== 'close') {
                return null; // settled by the other session's result
            }
            return self::isWinningBid($bid, $existing, $session);
        };
        $store = static function () use ($tx, $marketId, $resultDate, $session, $panna, $digit): void {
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
        };
        $summary = self::settle($tx, $marketId, $resultDate, self::multipliers($tx, $category), $outcome, $preview, $store);
        return ['digit' => $digit] + $summary;
    }

    /**
     * Stores a Galidesawar Jodi and settles the draw's bids. Must be called inside an open DB transaction.
     *
     * @return array<string, mixed>
     */
    public static function applyJodiAndSettle(
        PDO $tx,
        int $marketId,
        string $resultDate,
        string $jodi,
        bool $preview = false
    ): array {
        if (!preg_match('/^\d{2}$/D', $jodi)) {
            throw new RuntimeException('Jodi must be 2 digits');
        }
        if (self::category($tx, $marketId) !== 'gali') {
            throw new RuntimeException('Game not found');
        }
        $store = static function () use ($tx, $marketId, $resultDate, $jodi): void {
            // result_date is unique per game, so a second declaration inserts nothing.
            $st = $tx->prepare(
                'INSERT IGNORE INTO market_results
                    (market_id, result_date, open_digit, close_digit, open_declared_at, close_declared_at)
                 VALUES (?, ?, ?, ?, NOW(), NOW())'
            );
            $st->execute([$marketId, $resultDate, $jodi[0], $jodi[1]]);
            if ($st->rowCount() === 0) {
                throw new RuntimeException('Result is already declared. Delete it first to declare again.');
            }
        };
        return self::settle(
            $tx,
            $marketId,
            $resultDate,
            SideGames::multipliers('gali'),
            static fn(array $bid): bool => SideGames::winsJodi((string) $bid['mode_key'], (string) $bid['number_val'], $jodi),
            $preview,
            $store
        );
    }

    /**
     * Pays the pending bids of a draw. The result is stored first, so that a bid being placed at that
     * moment either is counted here or is refused.
     *
     * @param array<string, float> $multipliers
     * @param callable(array): ?bool $outcome won, lost, or null for bids this result does not decide
     * @return array<string, mixed>
     */
    private static function settle(
        PDO $tx,
        int $marketId,
        string $resultDate,
        array $multipliers,
        callable $outcome,
        bool $preview,
        callable $store
    ): array {
        if (!$preview) {
            $store();
        }
        $bSt = $tx->prepare(
            'SELECT b.*, u.name AS user_name, u.mobile
             FROM bids b
             INNER JOIN users u ON u.id = b.user_id
             WHERE b.market_id = ? AND b.bid_date = ? AND b.status = "pending"
             FOR UPDATE'
        );
        $bSt->execute([$marketId, $resultDate]);

        $winners = [];
        $loserIds = [];
        $totalBid = 0.0;
        $totalWin = 0.0;
        foreach ($bSt->fetchAll() as $bid) {
            $won = $outcome($bid);
            if ($won === null) {
                continue;
            }
            $points = (float) $bid['points'];
            $totalBid += $points;
            if (!$won) {
                $loserIds[] = (int) $bid['id'];
                continue;
            }
            $amount = round($points * ($multipliers[$bid['mode_key']] ?? 1.0), 2);
            $totalWin += $amount;
            $winners[] = [
                'bid_id' => (int) $bid['id'],
                'user_id' => (int) $bid['user_id'],
                'user_name' => $bid['user_name'],
                'mobile' => $bid['mobile'],
                'mode_key' => $bid['mode_key'],
                'number_val' => $bid['number_val'],
                'points' => $points,
                'won_amount' => $amount,
            ];
        }

        if ($preview) {
            return [
                'preview' => true,
                'total_bid_amount' => round($totalBid, 2),
                'total_winning_amount' => round($totalWin, 2),
                'winners' => $winners,
            ];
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
            'winners_count' => count($winners),
            'losers_count' => count($loserIds),
            'total_winning_amount' => round($totalWin, 2),
        ];
    }

    /**
     * Returns the points of a draw's bids and takes back what they won. $condition is SQL from this code, never input.
     */
    public static function refundBids(PDO $tx, int $marketId, string $resultDate, string $condition = '1 = 1'): int
    {
        $st = $tx->prepare(
            "SELECT b.id, b.user_id, b.points, b.won_amount, b.status, u.name AS user_name, u.mobile
             FROM bids b
             INNER JOIN users u ON u.id = b.user_id
             WHERE b.market_id = ? AND b.bid_date = ? AND $condition AND b.status != 'reverted'
             FOR UPDATE"
        );
        $st->execute([$marketId, $resultDate]);
        $bids = $st->fetchAll();

        $upd = $tx->prepare('UPDATE bids SET status = "reverted", won_amount = 0 WHERE id = ?');
        foreach ($bids as $b) {
            $id = (int) $b['id'];
            $userId = (int) $b['user_id'];
            // Points first, so the user has the most balance before a winning is taken back.
            LedgerService::apply($tx, $userId, 'credit', 'bid_revert', (float) $b['points'], "Refund reverted bid #$id", $id);
            if ($b['status'] === 'won' && (float) $b['won_amount'] > 0) {
                try {
                    LedgerService::apply(
                        $tx,
                        $userId,
                        'debit',
                        'bid_revert',
                        (float) $b['won_amount'],
                        "Revert winning payout for bid #$id",
                        $id
                    );
                } catch (RuntimeException) {
                    throw new RuntimeException(
                        "Cannot revert bid #$id for {$b['user_name']} ({$b['mobile']}): insufficient balance to reverse "
                        . "winning payout ₹{$b['won_amount']}. Adjust user balance first."
                    );
                }
            }
            $upd->execute([$id]);
        }
        return count($bids);
    }

    private static function category(PDO $tx, int $marketId): string
    {
        $st = $tx->prepare('SELECT * FROM markets WHERE id = ?');
        $st->execute([$marketId]);
        $market = $st->fetch() ?: throw new RuntimeException('Game not found');
        return (string) ($market['category'] ?? 'main');
    }

    /** What one point pays, per bid mode. @return array<string, float> */
    public static function multipliers(PDO $pdo, string $category): array
    {
        if (SideGames::has($category)) {
            return SideGames::multipliers($category);
        }
        $out = [];
        foreach ($pdo->query('SELECT mode_key, base_amount, payout_amount FROM game_rates')->fetchAll() as $r) {
            $out[$r['mode_key']] = (float) $r['payout_amount'] / max(1.0, (float) $r['base_amount']);
        }
        return $out;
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
