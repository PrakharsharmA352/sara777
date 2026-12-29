<?php
declare(strict_types=1);

namespace App\Core;

use DateTimeImmutable;

/**
 * Starline and Galidesawar: games with one result per draw.
 * Starline's result is a panna and its digit; Galidesawar's is a Jodi.
 */
final class SideGames
{
    /** Bid modes per category: rate key in Game Rates, title there, default payout for 10. */
    public const MODES = [
        'gali' => [
            'left_digit' => ['gali_left_digit', 'Left Digit', 100],
            'right_digit' => ['gali_right_digit', 'Right Digit', 100],
            'jodi' => ['gali_jodi', 'Jodi Digit', 1000],
        ],
        'starline' => [
            'single_digits' => ['starline_single_digit', 'Starline Single Digit', 100],
            'single_pana' => ['starline_single_pana', 'Starline Single Pana', 1500],
            'double_pana' => ['starline_double_pana', 'Starline Double Pana', 3000],
            'triple_paana' => ['starline_triple_pana', 'Starline Tripple Pana', 9000],
        ],
    ];

    /** Draws before this hour take bids from this hour the day before, or players would have to bid at night. */
    private const EARLY_HOUR = 6;

    public static function has(string $category): bool
    {
        return isset(self::MODES[$category]);
    }

    /** @return array<int, array{title: string, mode_key: string, bid_mode: string, base_amount: float|int, payout_amount: float|int}> */
    public static function rates(string $category): array
    {
        $saved = Settings::group('extra_rates');
        $out = [];
        foreach (self::MODES[$category] as $mode => [$key, $title, $payout]) {
            $out[] = [
                'title' => $title,
                'mode_key' => $key,
                'bid_mode' => $mode,
                'base_amount' => $saved[$key][0] ?? 10,
                'payout_amount' => $saved[$key][1] ?? $payout,
            ];
        }
        return $out;
    }

    /** What one point pays, per bid mode. @return array<string, float> */
    public static function multipliers(string $category): array
    {
        $out = [];
        foreach (self::rates($category) as $r) {
            $out[$r['bid_mode']] = (float) $r['payout_amount'] / max(1.0, (float) $r['base_amount']);
        }
        return $out;
    }

    /** The minimum bid of Main Settings, which has no separate value for these games. */
    public static function minBid(): float
    {
        $min = Settings::number(Settings::group('main'), 'min_bid');
        return $min > 0 ? $min : 10.0;
    }

    public static function validNumber(string $mode, string $number): bool
    {
        $distinct = ['single_pana' => 3, 'double_pana' => 2, 'triple_paana' => 1][$mode] ?? null;
        if ($distinct !== null) {
            return preg_match('/^\d{3}$/D', $number) === 1 && count(array_unique(str_split($number))) === $distinct;
        }
        return preg_match($mode === 'jodi' ? '/^\d{2}$/D' : '/^\d$/D', $number) === 1;
    }

    public static function winsJodi(string $mode, string $number, string $jodi): bool
    {
        return match ($mode) {
            'jodi' => $number === $jodi,
            'left_digit' => $number === $jodi[0],
            'right_digit' => $number === $jodi[1],
            default => false,
        };
    }

    /**
     * Same shape as MarketScheduleHelper::status(). Bids close at the game's Open Time, or once its result is in.
     *
     * @param array<string, mixed> $market
     * @param ?array<string, mixed> $resultRow Result row of the draw date
     */
    public static function status(array $market, ?array $resultRow, DateTimeImmutable $now): array
    {
        $draw = MarketScheduleHelper::toSeconds((string) ($market['open_time'] ?? '00:00:00'));
        $clock = ((int) $now->format('H') * 3600) + ((int) $now->format('i') * 60) + (int) $now->format('s');
        $early = $draw < self::EARLY_HOUR * 3600;
        $forTomorrow = $early && $clock >= self::EARLY_HOUR * 3600;
        $date = ($forTomorrow ? $now->modify('+1 day') : $now)->format('Y-m-d');

        $open = ($forTomorrow || $clock < $draw)
            && !isset($resultRow['open_digit'])
            && (int) ($market['is_active'] ?? 1) === 1
            && (int) ($market['betting_on'] ?? 1) === 1
            && empty($market['deleted_at'])
            && MarketScheduleHelper::playsOn($market, $date);

        return [
            'draw_date' => $date,
            'is_open_for_betting' => $open,
            'open_session_open' => $open,
            'close_session_open' => false,
            'status_label' => $open ? 'Market Running' : 'Market Close',
        ];
    }

    /** "128-1" for Starline, "47" for Galidesawar, with stars until it is declared. */
    public static function display(string $category, ?array $resultRow): string
    {
        return $category === 'gali'
            ? ($resultRow['open_digit'] ?? '*') . ($resultRow['close_digit'] ?? '*')
            : ($resultRow['open_panna'] ?? '***') . '-' . ($resultRow['open_digit'] ?? '*');
    }
}
