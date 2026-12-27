<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Database;
use RuntimeException;
use Throwable;

/**
 * Syncs live markets, timings, and results from SattaAPI into MySQL
 * and settles newly declared open/close results automatically.
 */
final class SattaSyncService
{
    private const SETTING_KEY = 'satta_api';

    /** @return array<string, mixed> */
    public static function defaultConfig(): array
    {
        return [
            'endpoint' => 'https://sattaapi.com/wp-json/satta/v1/results',
            'api_key' => 'HBLOL5BYBNOKTSIRFEN3',
            'domain_key' => 'AAPF94QZ0CT9OZADHDFG6C7KQ',
            'domain' => 'sara777.work',
            'auto_sync' => true,
            'expiry' => '',
            'last_sync_at' => null,
            'last_sync_status' => 'never',
            'last_sync_message' => 'Not synced yet',
            'last_synced_count' => 0,
            'last_results_updated' => 0,
            'last_bids_settled' => 0,
        ];
    }

    /** @return array<string, mixed> */
    public static function getConfig(): array
    {
        $defaults = self::defaultConfig();
        $st = Database::pdo()->prepare('SELECT value_json FROM app_settings WHERE setting_key = ? LIMIT 1');
        $st->execute([self::SETTING_KEY]);
        $row = $st->fetch();
        if (!$row) {
            return $defaults;
        }
        $decoded = json_decode((string) $row['value_json'], true);
        if (!is_array($decoded)) {
            return $defaults;
        }
        return array_merge($defaults, $decoded);
    }

    /** @param array<string, mixed> $cfg */
    public static function saveConfig(array $cfg): void
    {
        $merged = array_merge(self::getConfig(), $cfg);
        $json = json_encode($merged, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        Database::pdo()->prepare(
            'INSERT INTO app_settings (setting_key, value_json) VALUES (?, ?)
             ON DUPLICATE KEY UPDATE value_json = VALUES(value_json)'
        )->execute([self::SETTING_KEY, $json]);
    }

    /**
     * Fetches live results from sattaapi.com and updates markets + market_results.
     *
     * @return array<string, mixed>
     */
    public static function sync(bool $force = false): array
    {
        $cfg = self::getConfig();
        if (!$force && empty($cfg['auto_sync'])) {
            return [
                'skipped' => true,
                'reason' => 'Auto-sync is disabled in Admin Panel',
                'synced_at' => date('Y-m-d H:i:s'),
            ];
        }

        try {
            $payload = self::fetchRemote($cfg);
            $expiry = (string) ($payload['expiry'] ?? ($cfg['expiry'] ?? ''));
            $items = $payload['results']['data'] ?? null;
            if (!is_array($items)) {
                throw new RuntimeException('Unexpected API response: missing results.data array');
            }

            $pdo = Database::pdo();
            $existingRows = $pdo->query('SELECT id, name, open_time, close_time, is_active, sort_order FROM markets')->fetchAll();
            $marketByName = [];
            $maxSort = 0;
            foreach ($existingRows as $m) {
                $key = strtoupper(trim((string) $m['name']));
                $marketByName[$key] = $m;
                $maxSort = max($maxSort, (int) $m['sort_order']);
            }

            $insMarket = $pdo->prepare(
                'INSERT INTO markets (name, open_time, close_time, is_active, sort_order) VALUES (?, ?, ?, 1, ?)'
            );
            $updMarket = $pdo->prepare(
                'UPDATE markets SET open_time = ?, close_time = ? WHERE id = ?'
            );

            $today = MarketScheduleHelper::now()->format('Y-m-d');
            $yesterday = MarketScheduleHelper::now()->modify('-1 day')->format('Y-m-d');

            $marketsSynced = 0;
            $marketsCreated = 0;
            $resultsUpdated = 0;
            $bidsSettled = 0;

            foreach ($items as $item) {
                if (!is_array($item)) {
                    continue;
                }
                $name = strtoupper(trim((string) ($item['name'] ?? '')));
                if ($name === '' || !MarketScheduleHelper::isAllowedMarket($name)) {
                    continue;
                }

                $openTime = MarketScheduleHelper::parseProviderTime((string) ($item['open_time'] ?? ''), '10:00:00');
                $closeTime = MarketScheduleHelper::parseProviderTime((string) ($item['close_time'] ?? ''), '22:00:00');

                if (isset($marketByName[$name])) {
                    $mId = (int) $marketByName[$name]['id'];
                    if ($marketByName[$name]['open_time'] !== $openTime || $marketByName[$name]['close_time'] !== $closeTime) {
                        $updMarket->execute([$openTime, $closeTime, $mId]);
                    }
                } else {
                    $maxSort++;
                    $insMarket->execute([$name, $openTime, $closeTime, $maxSort]);
                    $mId = (int) $pdo->lastInsertId();
                    $marketByName[$name] = [
                        'id' => $mId,
                        'name' => $name,
                        'open_time' => $openTime,
                        'close_time' => $closeTime,
                        'is_active' => 1,
                        'sort_order' => $maxSort,
                    ];
                    $marketsCreated++;
                }
                $marketsSynced++;

                $openPanna = trim((string) ($item['open'] ?? ''));
                $closePanna = trim((string) ($item['close'] ?? ''));
                $dateStr = trim((string) ($item['date'] ?? ''));

                if ($dateStr === '' || GameSettlementHelper::digitFromPanna($openPanna) === null) {
                    continue;
                }

                $drawDate = MarketScheduleHelper::resolveDrawDate($openTime, $closeTime, $dateStr);
                $hasClose = GameSettlementHelper::digitFromPanna($closePanna) !== null;

                // Load existing result row to avoid redundant re-settlement
                $rSt = $pdo->prepare('SELECT open_panna, close_panna FROM market_results WHERE market_id = ? AND result_date = ? LIMIT 1');
                $rSt->execute([$mId, $drawDate]);
                $existingResult = $rSt->fetch() ?: ['open_panna' => null, 'close_panna' => null];

                $isRecentDraw = ($drawDate === $today || $drawDate === $yesterday);

                if (empty($existingResult['open_panna'])) {
                    if ($isRecentDraw) {
                        $res = Database::transaction(
                            fn($tx) => GameSettlementHelper::applyResultAndSettle($tx, $mId, $drawDate, 'open', $openPanna, false)
                        );
                        $bidsSettled += (int) ($res['winners_count'] ?? 0) + (int) ($res['losers_count'] ?? 0);
                        $existingResult['open_panna'] = $openPanna;
                    } else {
                        $od = GameSettlementHelper::digitFromPanna($openPanna);
                        $pdo->prepare(
                            'INSERT INTO market_results (market_id, result_date, open_panna, open_digit, open_declared_at)
                             VALUES (?, ?, ?, ?, NOW())
                             ON DUPLICATE KEY UPDATE
                               open_panna = IF(open_panna IS NULL, VALUES(open_panna), open_panna),
                               open_digit = IF(open_digit IS NULL, VALUES(open_digit), open_digit)'
                        )->execute([$mId, $drawDate, $openPanna, $od]);
                    }
                    $resultsUpdated++;
                }

                if ($hasClose && empty($existingResult['close_panna']) && !empty($existingResult['open_panna'])) {
                    if ($isRecentDraw) {
                        $res = Database::transaction(
                            fn($tx) => GameSettlementHelper::applyResultAndSettle($tx, $mId, $drawDate, 'close', $closePanna, false)
                        );
                        $bidsSettled += (int) ($res['winners_count'] ?? 0) + (int) ($res['losers_count'] ?? 0);
                        $existingResult['close_panna'] = $closePanna;
                    } else {
                        $cd = GameSettlementHelper::digitFromPanna($closePanna);
                        $pdo->prepare(
                            'INSERT INTO market_results (market_id, result_date, close_panna, close_digit, close_declared_at)
                             VALUES (?, ?, ?, ?, NOW())
                             ON DUPLICATE KEY UPDATE
                               close_panna = IF(close_panna IS NULL, VALUES(close_panna), close_panna),
                               close_digit = IF(close_digit IS NULL, VALUES(close_digit), close_digit)'
                        )->execute([$mId, $drawDate, $closePanna, $cd]);
                    }
                    $resultsUpdated++;
                }
            }

            $syncedAt = MarketScheduleHelper::now()->format('Y-m-d H:i:s');
            $summary = [
                'skipped' => false,
                'synced_at' => $syncedAt,
                'expiry' => $expiry,
                'markets_synced' => $marketsSynced,
                'markets_created' => $marketsCreated,
                'results_updated' => $resultsUpdated,
                'bids_settled' => $bidsSettled,
            ];

            self::saveConfig([
                'expiry' => $expiry,
                'last_sync_at' => $syncedAt,
                'last_sync_status' => 'ok',
                'last_sync_message' => "Synced $marketsSynced markets ($marketsCreated new), $resultsUpdated result updates, $bidsSettled bids settled",
                'last_synced_count' => $marketsSynced,
                'last_results_updated' => $resultsUpdated,
                'last_bids_settled' => $bidsSettled,
            ]);

            return $summary;
        } catch (Throwable $e) {
            self::saveConfig([
                'last_sync_at' => MarketScheduleHelper::now()->format('Y-m-d H:i:s'),
                'last_sync_status' => 'error',
                'last_sync_message' => $e->getMessage(),
            ]);
            throw $e;
        }
    }

    /**
     * @param array<string, mixed> $cfg
     * @return array<string, mixed>
     */
    private static function fetchRemote(array $cfg): array
    {
        $url = trim((string) ($cfg['endpoint'] ?? ''));
        if ($url === '') {
            throw new RuntimeException('Satta API endpoint is empty');
        }

        $body = json_encode([
            'api_key' => (string) ($cfg['api_key'] ?? ''),
            'domain_key' => (string) ($cfg['domain_key'] ?? ''),
            'domain' => (string) ($cfg['domain'] ?? 'sara777.work'),
        ], JSON_THROW_ON_ERROR);

        $raw = null;
        $statusCode = 0;

        if (function_exists('curl_init')) {
            $ch = curl_init($url);
            curl_setopt_array($ch, [
                CURLOPT_POST => true,
                CURLOPT_POSTFIELDS => $body,
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_TIMEOUT => 20,
                CURLOPT_CONNECTTIMEOUT => 10,
                CURLOPT_HTTPHEADER => [
                    'Content-Type: application/json',
                    'Accept: application/json',
                ],
            ]);
            $res = curl_exec($ch);
            $err = curl_error($ch);
            $statusCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            curl_close($ch);
            if ($res === false) {
                throw new RuntimeException('Satta API curl error: ' . $err);
            }
            $raw = (string) $res;
        } else {
            $ctx = stream_context_create([
                'http' => [
                    'method' => 'POST',
                    'header' => "Content-Type: application/json\r\nAccept: application/json\r\n",
                    'content' => $body,
                    'timeout' => 20,
                    'ignore_errors' => true,
                ],
            ]);
            $res = @file_get_contents($url, false, $ctx);
            if ($res === false) {
                throw new RuntimeException('Failed to reach Satta API endpoint');
            }
            $raw = $res;
            $statusCode = 200;
        }

        if ($statusCode >= 400) {
            throw new RuntimeException("Satta API returned HTTP $statusCode");
        }

        $decoded = json_decode($raw, true);
        if (!is_array($decoded)) {
            throw new RuntimeException('Invalid JSON from Satta API');
        }
        if (empty($decoded['results']['status'])) {
            $msg = (string) ($decoded['results']['message'] ?? $decoded['message'] ?? 'Provider returned failure status');
            throw new RuntimeException('Satta API error: ' . $msg);
        }

        return $decoded;
    }
}
