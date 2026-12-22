<?php
declare(strict_types=1);

namespace App\Core;

/**
 * Helper for Panna -> Digit calculation and winning bid evaluation.
 */
final class GameSettlementHelper
{
    public static function digitFromPanna(string $panna): ?string
    {
        if (!preg_match('/^\d{3}$/', $panna)) {
            return null;
        }
        $sum = (int) $panna[0] + (int) $panna[1] + (int) $panna[2];
        return (string) ($sum % 10);
    }

    /**
     * Checks whether a bid matches the declared result for the requested session.
     *
     * @param array<string, mixed> $bid
     * @param array<string, mixed> $resultRow
     */
    public static function isWinningBid(array $bid, array $resultRow, string $declaredSession): bool
    {
        $mode = (string) $bid['mode_key'];
        $num = (string) $bid['number_val'];
        $bidSession = (string) $bid['session'];

        $openPanna = $resultRow['open_panna'] ?? null;
        $openDigit = $resultRow['open_digit'] ?? null;
        $closeDigit = $resultRow['close_digit'] ?? null;
        $closePanna = $resultRow['close_panna'] ?? null;

        // Jodi & Sangam settle when close result completes
        if (in_array($mode, ['jodi', 'jodi_bulk', 'red_jodi', 'jodi_family'], true)) {
            return $declaredSession === 'close'
                && $openDigit !== null
                && $closeDigit !== null
                && $num === ($openDigit . $closeDigit);
        }

        if ($mode === 'full_sangam') {
            return $declaredSession === 'close'
                && $openPanna !== null
                && $closePanna !== null
                && preg_replace('/\s+/', '', $num) === ($openPanna . '-' . $closePanna);
        }

        if ($mode === 'half_sangam') {
            if ($declaredSession !== 'close' || $openPanna === null || $closePanna === null) {
                return false;
            }
            $clean = preg_replace('/\s+/', '', $num);
            return $clean === ($openPanna . '-' . $closeDigit)
                || $clean === ($openDigit . '-' . $closePanna);
        }

        // Session-specific modes (Single Digit, Pana, Motor, SP DP TP, Family Pana)
        if ($bidSession !== $declaredSession) {
            return false;
        }
        $targetDigit = $declaredSession === 'open' ? $openDigit : $closeDigit;
        $targetPanna = $declaredSession === 'open' ? $openPanna : $closePanna;

        if (in_array($mode, ['single_digits', 'single_digits_bulk'], true)) {
            return $targetDigit !== null && $num === $targetDigit;
        }

        if ($mode === 'two_digit_pana' && $targetPanna !== null) {
            return strlen($num) === 2 && str_contains($targetPanna, $num);
        }

        return $targetPanna !== null && $num === $targetPanna;
    }
}
