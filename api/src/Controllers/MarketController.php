<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\Jwt;
use App\Core\MarketScheduleHelper;
use App\Core\Request;
use App\Core\Response;
use App\Core\Settings;
use App\Core\SideGames;
use Throwable;

final class MarketController
{
    public function index(Request $req): never
    {
        $category = $req->query('category', 'main');
        $category = SideGames::has($category) ? $category : 'main';
        $now = MarketScheduleHelper::now();
        $today = $now->format('Y-m-d');
        $yesterday = $now->modify('-1 day')->format('Y-m-d');

        $pdo = Database::pdo();
        $markets = $pdo->query(
            'SELECT *
             FROM markets
             WHERE is_active = 1
             ORDER BY open_time ASC, sort_order ASC, id ASC'
        )->fetchAll();

        $rSt = $pdo->prepare(
            'SELECT market_id, result_date, open_panna, open_digit, close_digit, close_panna
             FROM market_results
             WHERE result_date IN (?, ?)'
        );
        $rSt->execute([$today, $yesterday]);
        $resultMap = [];
        foreach ($rSt->fetchAll() as $res) {
            $resultMap[$res['market_id'] . ':' . $res['result_date']] = $res;
        }

        foreach ($markets as &$row) {
            $preStatus = MarketScheduleHelper::status($row, null, $now);
            $drawDate = $preStatus['draw_date'];
            $resRow = $resultMap[$row['id'] . ':' . $drawDate] ?? null;
            $status = MarketScheduleHelper::status($row, $resRow, $now);

            $row['open_panna'] = $resRow['open_panna'] ?? null;
            $row['open_digit'] = $resRow['open_digit'] ?? null;
            $row['close_digit'] = $resRow['close_digit'] ?? null;
            $row['close_panna'] = $resRow['close_panna'] ?? null;

            $op = $row['open_panna'] ?? '***';
            $od = $row['open_digit'] ?? '*';
            $cd = $row['close_digit'] ?? '*';
            $cp = $row['close_panna'] ?? '***';
            $row['result_display'] = "$op - $od$cd - $cp";
            if ($category !== 'main') {
                // Shows today's result even when bids are already open for tomorrow's draw.
                $row['result_display'] = SideGames::display($category, $resultMap[$row['id'] . ':' . $today] ?? null);
            }
            $row['draw_date'] = $status['draw_date'];
            $row['is_open_for_betting'] = $status['is_open_for_betting'];
            $row['open_session_open'] = $status['open_session_open'];
            $row['close_session_open'] = $status['close_session_open'];
            $row['status_label'] = $status['status_label'];
        }
        unset($row);

        $markets = array_values(array_filter(
            $markets,
            static fn(array $m): bool => $category === 'main'
                ? MarketScheduleHelper::isListed($m)
                : ($m['category'] ?? 'main') === $category && empty($m['deleted_at'])
        ));

        // Keep markets in their fixed opening-time order (closed games stay in place)
        Response::ok($markets);
    }

    public function chart(Request $req, array $params): never
    {
        $marketId = (int) ($params['id'] ?? 0);
        if ($marketId <= 0) {
            Response::error('Invalid market ID', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT result_date, open_panna, open_digit, close_digit, close_panna
             FROM market_results
             WHERE market_id = ?
             ORDER BY result_date DESC
             LIMIT 90'
        );
        $st->execute([$marketId]);
        $rows = $st->fetchAll();

        foreach ($rows as &$row) {
            $row['jodi'] = ($row['open_digit'] ?? '*') . ($row['close_digit'] ?? '*');
        }
        unset($row);

        Response::ok($rows);
    }

    public function rates(Request $req): never
    {
        $category = $req->query('category');
        if (SideGames::has($category)) {
            // Keyed by the mode the app bids with.
            Response::ok(array_map(static fn(array $r): array => [
                'mode_key' => $r['bid_mode'],
                'title' => $r['title'],
                'min_bid' => number_format(SideGames::minBid(), 2, '.', ''),
                'base_amount' => $r['base_amount'],
                'payout_amount' => $r['payout_amount'],
            ], SideGames::rates($category)));
        }
        $rows = Database::pdo()
            ->query('SELECT id, mode_key, title, min_bid, base_amount, payout_amount FROM game_rates ORDER BY id ASC')
            ->fetchAll();
        $minBid = Settings::number(Settings::group('main'), 'min_bid');
        if ($minBid > 0) {
            foreach ($rows as &$row) {
                $row['min_bid'] = number_format($minBid, 2, '.', '');
            }
            unset($row);
        }
        Response::ok($rows);
    }

    public function settings(Request $req): never
    {
        $out = array_intersect_key(Settings::all(), array_flip(Settings::PUBLIC_GROUPS));
        // The app shows plain text; the formatted copies are only for the admin editors.
        unset($out['main']['withdraw_html'], $out['main']['add_money_html'], $out['how_to_play']['html']);
        // A manual UPI, when filled, is the one players pay to.
        if (!empty($out['main']['manual_upi'])) {
            $out['main']['upi_id'] = $out['main']['manual_upi'];
        }
        $out['sliders'] = ['images' => SliderController::activeImages()];
        Response::ok($out);
    }

    public function notifications(Request $req): never
    {
        // Open to everyone; a signed-in player also gets the ones sent only to them.
        $userId = 0;
        try {
            $claims = Jwt::decode((string) $req->bearerToken());
            $userId = $claims['role'] === 'user' ? (int) $claims['sub'] : 0;
        } catch (Throwable) {
        }
        $st = Database::pdo()->prepare(
            'SELECT id, title, body, created_at FROM notifications
             WHERE user_id IS NULL OR user_id = ? ORDER BY id DESC LIMIT 50'
        );
        $st->execute([$userId]);
        Response::ok($st->fetchAll());
    }
}
