<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\MarketScheduleHelper;
use App\Core\Request;
use App\Core\Response;

final class MarketController
{
    public function index(Request $req): never
    {
        $now = MarketScheduleHelper::now();
        $today = $now->format('Y-m-d');
        $yesterday = $now->modify('-1 day')->format('Y-m-d');

        $pdo = Database::pdo();
        $markets = $pdo->query(
            'SELECT id, name, open_time, close_time, is_active, sort_order
             FROM markets
             WHERE is_active = 1
             ORDER BY sort_order ASC, id ASC'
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
            $row['draw_date'] = $status['draw_date'];
            $row['is_open_for_betting'] = $status['is_open_for_betting'];
            $row['open_session_open'] = $status['open_session_open'];
            $row['close_session_open'] = $status['close_session_open'];
            $row['status_label'] = $status['status_label'];
        }
        unset($row);

        // Show open markets first, then closed markets, preserving sort_order within each group
        usort($markets, static function (array $a, array $b): int {
            $openCmp = ((int) $b['is_open_for_betting']) <=> ((int) $a['is_open_for_betting']);
            if ($openCmp !== 0) {
                return $openCmp;
            }
            return ((int) $a['sort_order']) <=> ((int) $b['sort_order']);
        });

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
        $rows = Database::pdo()
            ->query('SELECT id, mode_key, title, min_bid, base_amount, payout_amount FROM game_rates ORDER BY id ASC')
            ->fetchAll();
        Response::ok($rows);
    }

    public function settings(Request $req): never
    {
        $rows = Database::pdo()->query('SELECT setting_key, value_json FROM app_settings')->fetchAll();
        $out = [];
        foreach ($rows as $row) {
            $out[$row['setting_key']] = json_decode((string) $row['value_json'], true);
        }
        Response::ok($out);
    }

    public function notifications(Request $req): never
    {
        $rows = Database::pdo()
            ->query('SELECT id, title, body, created_at FROM notifications WHERE user_id IS NULL ORDER BY id DESC LIMIT 50')
            ->fetchAll();
        Response::ok($rows);
    }
}
