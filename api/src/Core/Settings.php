<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Database;
use DateTimeImmutable;
use PDO;

/** Reads the app_settings groups and applies the limits an admin sets in Main Settings. */
final class Settings
{
    /** Groups the player app may read. Anything else (API keys, gateway key) stays private. */
    public const PUBLIC_GROUPS = ['main', 'contact', 'how_to_play', 'sliders', 'withdraw_days'];

    public static function group(string $key, ?PDO $pdo = null): array
    {
        $st = ($pdo ?? Database::pdo())->prepare('SELECT value_json FROM app_settings WHERE setting_key = ? LIMIT 1');
        $st->execute([$key]);
        $value = json_decode((string) $st->fetchColumn(), true);
        return is_array($value) ? $value : [];
    }

    public static function save(string $key, array $value): void
    {
        Database::pdo()->prepare(
            'INSERT INTO app_settings (setting_key, value_json) VALUES (?, ?)
             ON DUPLICATE KEY UPDATE value_json = VALUES(value_json)'
        )->execute([$key, json_encode($value, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)]);
    }

    /** @return array<string, mixed> */
    public static function all(): array
    {
        $out = [];
        foreach (Database::pdo()->query('SELECT setting_key, value_json FROM app_settings')->fetchAll() as $row) {
            $out[$row['setting_key']] = json_decode((string) $row['value_json'], true);
        }
        return $out;
    }

    public static function number(array $group, string $key, float $default = 0): float
    {
        return isset($group[$key]) && is_numeric($group[$key]) ? (float) $group[$key] : $default;
    }

    /** Why a withdrawal cannot be requested at $now, or null when it can. */
    public static function withdrawBlockedReason(DateTimeImmutable $now): ?string
    {
        $main = self::group('main');
        $day = $now->format('l');
        $days = self::group('withdraw_days');
        $closed = $days !== []
            ? array_key_exists($day, $days) && !$days[$day]
            : in_array($day, (array) ($main['withdraw_closed_days'] ?? []), true);
        if ($closed) {
            return "Withdrawal is closed on $day";
        }

        $open = self::minutes($main['withdraw_open_time'] ?? null);
        $close = self::minutes($main['withdraw_close_time'] ?? null);
        if ($open === null || $close === null || $open === $close) {
            return null;
        }
        $at = (int) $now->format('G') * 60 + (int) $now->format('i');
        $inside = $open < $close ? $at >= $open && $at < $close : $at >= $open || $at < $close;
        return $inside ? null : "Withdrawal time is {$main['withdraw_open_time']} to {$main['withdraw_close_time']}";
    }

    private static function minutes(mixed $time): ?int
    {
        $ts = is_string($time) && trim($time) !== '' ? strtotime('2000-01-01 ' . $time) : false;
        return $ts === false ? null : (int) date('G', $ts) * 60 + (int) date('i', $ts);
    }
}
