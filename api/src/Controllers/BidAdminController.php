<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\LedgerService;
use App\Core\Request;
use App\Core\Response;
use PDO;
use RuntimeException;
use Throwable;

/** Edit and delete single bids from User Bid History. */
final class BidAdminController
{
    /** Changes the number and points of a bid whose result is still open; the wallet gets the difference. */
    public function update(Request $req, array $params): never
    {
        $id = (int) $params['id'];
        $number = preg_replace('/\s+/', '', $req->str('number_val')) ?? '';
        $rawPoints = $req->body()['points'] ?? null;
        $points = is_numeric($rawPoints) ? round((float) $rawPoints, 2) : 0.0;
        if (!is_finite($points) || $points <= 0) {
            Response::error('Enter valid points', 422);
        }

        $this->run(static function (PDO $tx) use ($id, $number, $points): void {
            $bid = self::lock($tx, $id);
            if ($bid['status'] !== 'pending') {
                throw new RuntimeException('Result is already declared for this bid, so it cannot be edited');
            }
            self::checkNumber($bid, $number);

            $change = round($points - (float) $bid['points'], 2);
            if ($change !== 0.0) {
                LedgerService::apply(
                    $tx,
                    (int) $bid['user_id'],
                    $change > 0 ? 'debit' : 'credit',
                    $change > 0 ? 'bid' : 'bid_revert',
                    abs($change),
                    "Bid #$id points changed from " . (float) $bid['points'] . " to $points",
                    $id
                );
            }
            $tx->prepare('UPDATE bids SET number_val = ?, points = ? WHERE id = ?')->execute([$number, $points, $id]);
        }, 'Bid updated');
    }

    /** Removes a bid as if it was never placed: points go back, and a paid win is taken back. */
    public function delete(Request $req, array $params): never
    {
        $id = (int) $params['id'];
        $this->run(static function (PDO $tx) use ($id): void {
            $bid = self::lock($tx, $id);
            if ($bid['status'] !== 'reverted') { // a reverted bid has already been refunded
                $user = (int) $bid['user_id'];
                LedgerService::apply($tx, $user, 'credit', 'bid_revert', (float) $bid['points'], "Refund deleted bid #$id", $id);
                if ($bid['status'] === 'won' && (float) $bid['won_amount'] > 0) {
                    LedgerService::apply(
                        $tx,
                        $user,
                        'debit',
                        'bid_revert',
                        (float) $bid['won_amount'],
                        "Winning taken back for deleted bid #$id",
                        $id
                    );
                }
            }
            $tx->prepare('DELETE FROM bids WHERE id = ?')->execute([$id]);
        }, 'Bid deleted');
    }

    private function run(callable $change, string $done): never
    {
        try {
            Database::transaction($change);
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 400);
        }
        Response::ok(null, $done);
    }

    private static function lock(PDO $tx, int $id): array
    {
        $st = $tx->prepare('SELECT * FROM bids WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        return $st->fetch() ?: throw new RuntimeException('Bid not found');
    }

    /** The new number must be the same kind as the old one, or it could never win or would win at the wrong rate. */
    private static function checkNumber(array $bid, string $number): void
    {
        $old = preg_replace('/\s+/', '', (string) $bid['number_val']) ?? '';
        $shape = '/^' . preg_replace('/\d/', '\d', preg_quote($old, '/')) . '$/D';
        $kinds = ['single_pana' => 3, 'single_pana_bulk' => 3, 'double_pana' => 2, 'double_pana_bulk' => 2, 'triple_paana' => 1];
        $distinct = $kinds[$bid['mode_key']] ?? null;
        if (
            !preg_match($shape, $number)
            || ($distinct !== null && $number !== $old && count(array_unique(str_split($number))) !== $distinct)
        ) {
            throw new RuntimeException('Enter a valid number for this game type');
        }
    }
}
