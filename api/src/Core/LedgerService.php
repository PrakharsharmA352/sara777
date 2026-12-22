<?php
declare(strict_types=1);

namespace App\Core;

use PDO;
use RuntimeException;

/**
 * Atomic wallet balance + immutable PassBook ledger helper.
 * Always call inside Database::transaction().
 */
final class LedgerService
{
    public static function apply(
        PDO $pdo,
        int $userId,
        string $direction,
        string $source,
        float $amount,
        string $remark,
        ?int $referenceId = null
    ): float {
        if ($amount <= 0) {
            throw new RuntimeException('Transaction amount must be positive');
        }

        $st = $pdo->prepare('SELECT wallet_balance FROM users WHERE id = ? FOR UPDATE');
        $st->execute([$userId]);
        $row = $st->fetch();
        if (!$row) {
            throw new RuntimeException('User not found');
        }

        $before = (float) $row['wallet_balance'];
        $after = $direction === 'credit'
            ? round($before + $amount, 2)
            : round($before - $amount, 2);

        if ($after < 0) {
            throw new RuntimeException('Insufficient wallet balance');
        }

        $upd = $pdo->prepare('UPDATE users SET wallet_balance = ? WHERE id = ?');
        $upd->execute([$after, $userId]);

        $ins = $pdo->prepare(
            'INSERT INTO wallet_transactions
             (user_id, direction, source, reference_id, amount, balance_before, balance_after, remark)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $ins->execute([$userId, $direction, $source, $referenceId, $amount, $before, $after, $remark]);

        return $after;
    }
}
