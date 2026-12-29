<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\GameSettlementHelper;
use App\Core\Request;
use App\Core\Response;
use App\Core\Schema;
use PDO;
use RuntimeException;
use Throwable;

/** Game actions outside the add/edit form, and Galidesawar results, which are a single Jodi. */
final class GameAdminController
{
    /** Hides a game everywhere. Its row stays, because old bids and results belong to it. */
    public function delete(Request $req, array $params): never
    {
        $game = self::game((int) ($params['id'] ?? 0));
        $st = Database::pdo()->prepare('SELECT COUNT(*) FROM bids WHERE market_id = ? AND status = "pending"');
        $st->execute([$game['id']]);
        $pending = (int) $st->fetchColumn();
        if ($pending > 0) {
            Response::error("{$game['name']} has $pending bid(s) without a result. Declare it or return the money first.", 422);
        }
        Database::pdo()->prepare('UPDATE markets SET deleted_at = NOW(), is_active = 0 WHERE id = ?')->execute([$game['id']]);
        Response::ok(null, 'Game deleted');
    }

    /** The Market Status switch: off closes betting while the game stays listed. */
    public function setBetting(Request $req, array $params): never
    {
        $game = self::game((int) ($params['id'] ?? 0));
        $on = !empty($req->body()['on']) ? 1 : 0;
        Database::pdo()->prepare('UPDATE markets SET betting_on = ? WHERE id = ?')->execute([$on, $game['id']]);
        Response::ok(null, $on ? 'Market opened' : 'Market closed');
    }

    public function declareJodi(Request $req): never
    {
        $game = self::game((int) ($req->body()['market_id'] ?? 0), 'gali');
        $date = self::date($req->str('result_date'));
        $jodi = $req->str('jodi');
        $preview = (bool) ($req->body()['preview'] ?? false);
        try {
            $summary = Database::transaction(
                static fn(PDO $tx): array =>
                    GameSettlementHelper::applyJodiAndSettle($tx, (int) $game['id'], $date, $jodi, $preview)
            );
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 422);
        }
        Response::ok($summary, $preview ? 'Winning preview generated' : 'Result declared and winners credited');
    }

    /** Removes a Jodi result; its bids are refunded and paid winnings taken back, as for the other games. */
    public function deleteJodi(Request $req, array $params): never
    {
        $game = self::game((int) ($params['id'] ?? 0), 'gali');
        $date = self::date((string) ($params['date'] ?? ''));
        try {
            $count = Database::transaction(static function (PDO $tx) use ($game, $date): int {
                $st = $tx->prepare('DELETE FROM market_results WHERE market_id = ? AND result_date = ?');
                $st->execute([$game['id'], $date]);
                if ($st->rowCount() === 0) {
                    throw new RuntimeException('Result not found');
                }
                return GameSettlementHelper::refundBids($tx, (int) $game['id'], $date);
            });
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 422);
        }
        Response::ok(['reverted_count' => $count], 'Result deleted and bids refunded');
    }

    private static function game(int $id, ?string $category = null): array
    {
        if (!Schema::hasGameColumns()) {
            Response::error('The database could not be updated for this action', 500);
        }
        $st = Database::pdo()->prepare('SELECT id, name, category FROM markets WHERE id = ? AND deleted_at IS NULL');
        $st->execute([$id]);
        $game = $st->fetch();
        if (!$game || ($category !== null && $game['category'] !== $category)) {
            Response::error('Game not found', 404);
        }
        return $game;
    }

    private static function date(string $value): string
    {
        if (!preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $value, $m) || !checkdate((int) $m[2], (int) $m[3], (int) $m[1])) {
            Response::error('result_date must be YYYY-MM-DD', 422);
        }
        return $value;
    }
}
