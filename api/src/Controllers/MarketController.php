<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\Request;
use App\Core\Response;

final class MarketController
{
    public function index(Request $req): never
    {
        $today = date('Y-m-d');
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT m.id, m.name, m.open_time, m.close_time, m.is_active,
                    r.open_panna, r.open_digit, r.close_digit, r.close_panna
             FROM markets m
             LEFT JOIN market_results r
               ON r.market_id = m.id AND r.result_date = ?
             WHERE m.is_active = 1
             ORDER BY m.sort_order ASC, m.id ASC'
        );
        $st->execute([$today]);
        $rows = $st->fetchAll();

        $nowTime = date('H:i:s');
        foreach ($rows as &$row) {
            $op = $row['open_panna'] ?? '***';
            $od = $row['open_digit'] ?? '*';
            $cd = $row['close_digit'] ?? '*';
            $cp = $row['close_panna'] ?? '***';
            $row['result_display'] = "$op - $od$cd - $cp";
            $row['is_open_for_betting'] = $nowTime < $row['close_time'];
        }
        unset($row);

        Response::ok($rows);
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
