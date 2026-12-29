<?php
declare(strict_types=1);

namespace App\Core;

use DateTimeImmutable;
use DateTimeZone;

/**
 * Shared IST schedule helper for day & overnight markets.
 */
final class MarketScheduleHelper
{
    /**
     * Exact whitelist of markets allowed to be visible in Sara777 app & synced by cron.
     *
     * @return array<int, string>
     */
    public static function allowedMarkets(): array
    {
        return [
            // Main 37 list
            'KARNATAKA DAY',
            'SRIDEVI MORNING',
            'MILAN MORNING',
            'TIME BAZAR MORNING',
            'BALAJI',
            'MADHUR MORNING',
            'SRIDEVI',
            'PADMAVATHI',
            'MADHURI',
            'KALYAN MORNING',
            'JANTA MORNING',
            'TIME BAZAR',
            'PRABHAT',
            'WORLI MUMBAI DAY',
            'MADHUR DAY',
            'TIME BAZAR DAY',
            'CENTRAL BOMBAY',
            'MILAN DAY',
            'RAJDHANI DAY',
            'MAIN BAZAR DAY',
            'SUPREME DAY',
            'KALYAN',
            'KARNATAKA NIGHT',
            'MADHURI NIGHT',
            'SRIDEVI NIGHT',
            'PADMAVATHI NIGHT',
            'MADHUR NIGHT',
            'SUPREME NIGHT',
            'MILAN NIGHT',
            'WORLI MUMBAI',
            'RAJDHANI NIGHT',
            'OLD MAIN MUMBAI',
            'BOMBAY NIGHT',
            'KALYAN NIGHT',
            'RATAN KHATRI',
            'OLD MUMBAI',
            'MAIN BAZAR',
            // Additional 8 markets
            'CENTRAL MUMBAI',
            'MAHAKAL',
            'TARA MUMBAI DAY',
            'TARA MUMBAI NIGHT',
            'SRIDEVI DAY',
            'SUPREME MORNING',
            'BAJRNAG MORNING',
            'BAJRANG MORNING',
            'BAJRANG NIGHT',
        ];
    }

    public static function isAllowedMarket(string $name): bool
    {
        $normalized = strtoupper(trim((string) preg_replace('/\s+/', ' ', $name)));
        return in_array($normalized, self::allowedMarkets(), true);
    }

    /** Main games the app and the panel list: known ones, and those the admin added. Rows need every column. */
    public static function isListed(array $market): bool
    {
        return ($market['category'] ?? 'main') === 'main'
            && empty($market['deleted_at'])
            && (!empty($market['is_custom']) || self::isAllowedMarket((string) ($market['name'] ?? '')));
    }

    /** False when the game is switched off for the weekday of $drawDate. */
    public static function playsOn(array $market, string $drawDate): bool
    {
        return match ((int) date('N', (int) strtotime($drawDate))) {
            6 => (int) ($market['open_saturday'] ?? 1) === 1,
            7 => (int) ($market['open_sunday'] ?? 1) === 1,
            default => true,
        };
    }

    public static function tz(): DateTimeZone
    {
        return new DateTimeZone('Asia/Kolkata');
    }

    public static function now(): DateTimeImmutable
    {
        return new DateTimeImmutable('now', self::tz());
    }

    public static function toSeconds(string $hms): int
    {
        $parts = explode(':', trim($hms));
        $h = (int) ($parts[0] ?? 0);
        $m = (int) ($parts[1] ?? 0);
        $s = (int) ($parts[2] ?? 0);
        return ($h * 3600) + ($m * 60) + $s;
    }

    /**
     * Parses provider time labels such as "11:40 AM" or "01:35 PM 03:00 PM"
     * into "HH:MM:SS" (taking the last valid time token when multiple appear).
     */
    public static function parseProviderTime(string $raw, string $fallback = '00:00:00'): string
    {
        if (preg_match_all('/\b(\d{1,2}:\d{2}\s*(?:AM|PM))\b/i', $raw, $matches) && !empty($matches[1])) {
            $token = strtoupper(trim((string) end($matches[1])));
            $dt = DateTimeImmutable::createFromFormat('g:i A', preg_replace('/\s+/', ' ', $token) ?? $token, self::tz());
            if ($dt !== false) {
                return $dt->format('H:i:s');
            }
        }
        if (preg_match('/^\d{2}:\d{2}(:\d{2})?$/', trim($raw))) {
            return strlen(trim($raw)) === 5 ? trim($raw) . ':00' : trim($raw);
        }
        return $fallback;
    }

    /**
     * Maps provider timestamp to the logical draw_date (YYYY-MM-DD).
     * Overnight markets (close <= open) that declare after midnight belong to yesterday's draw.
     */
    public static function resolveDrawDate(string $openTime, string $closeTime, string $providerDateTime): string
    {
        $tz = self::tz();
        $dt = DateTimeImmutable::createFromFormat('Y-m-d H:i:s', trim($providerDateTime), $tz);
        if ($dt === false) {
            try {
                $dt = new DateTimeImmutable(trim($providerDateTime), $tz);
            } catch (\Throwable) {
                $dt = self::now();
            }
        }

        $openSec = self::toSeconds($openTime);
        $closeSec = self::toSeconds($closeTime);
        $resSec = ((int) $dt->format('H') * 3600) + ((int) $dt->format('i') * 60) + (int) $dt->format('s');

        if ($closeSec <= $openSec && $resSec < $openSec && $resSec < 12 * 3600) {
            return $dt->modify('-1 day')->format('Y-m-d');
        }
        return $dt->format('Y-m-d');
    }

    /**
     * Evaluates whether a market is open for Open/Close betting at $now.
     *
     * @param array<string, mixed> $market
     * @param ?array<string, mixed> $resultRow Result row for the resolved draw_date
     * @return array{draw_date: string, is_open_for_betting: bool, open_session_open: bool, close_session_open: bool, status_label: string}
     */
    public static function status(array $market, ?array $resultRow = null, ?DateTimeImmutable $now = null): array
    {
        $now ??= self::now();
        if (SideGames::has((string) ($market['category'] ?? 'main'))) {
            return SideGames::status($market, $resultRow, $now);
        }
        $openTime = (string) ($market['open_time'] ?? '00:00:00');
        $closeTime = (string) ($market['close_time'] ?? '00:00:00');
        $openSec = self::toSeconds($openTime);
        $closeSec = self::toSeconds($closeTime);
        $nowSec = ((int) $now->format('H') * 3600) + ((int) $now->format('i') * 60) + (int) $now->format('s');

        $isOvernight = $closeSec <= $openSec;
        if ($isOvernight && $nowSec < $closeSec) {
            $drawDate = $now->modify('-1 day')->format('Y-m-d');
        } else {
            $drawDate = $now->format('Y-m-d');
        }

        if (
            (int) ($market['is_active'] ?? 1) !== 1
            || (int) ($market['betting_on'] ?? 1) !== 1
            || !self::playsOn($market, $drawDate)
        ) {
            return [
                'draw_date' => $drawDate,
                'is_open_for_betting' => false,
                'open_session_open' => false,
                'close_session_open' => false,
                'status_label' => 'Market Close',
            ];
        }

        $openOpen = false;
        $closeOpen = false;

        if (!$isOvernight) {
            if ($nowSec < $openSec) {
                $openOpen = true;
                $closeOpen = true;
            } elseif ($nowSec < $closeSec) {
                $openOpen = false;
                $closeOpen = true;
            }
        } else {
            // Overnight (e.g. 22:00 -> 00:10):
            // 00:00..close => close still open for yesterday's draw
            // close..06:00 => market resting/closed right after close result
            // 06:00..open  => open & close open for tonight's draw
            // open..23:59  => close open for tonight's draw
            $morningCutoff = max($closeSec, 6 * 3600);
            if ($nowSec < $closeSec) {
                $openOpen = false;
                $closeOpen = true;
            } elseif ($nowSec < $morningCutoff) {
                $openOpen = false;
                $closeOpen = false;
            } elseif ($nowSec < $openSec) {
                $openOpen = true;
                $closeOpen = true;
            } else {
                $openOpen = false;
                $closeOpen = true;
            }
        }

        if ($resultRow !== null) {
            if (!empty($resultRow['open_panna'])) {
                $openOpen = false;
            }
            if (!empty($resultRow['close_panna'])) {
                $openOpen = false;
                $closeOpen = false;
            }
        }

        $isOpen = $openOpen || $closeOpen;
        $label = $isOpen ? 'Market Running' : 'Market Close';

        return [
            'draw_date' => $drawDate,
            'is_open_for_betting' => $isOpen,
            'open_session_open' => $openOpen,
            'close_session_open' => $closeOpen,
            'status_label' => $label,
        ];
    }
}
