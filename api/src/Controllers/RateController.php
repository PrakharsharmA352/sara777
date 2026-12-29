<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\Request;
use App\Core\Response;
use App\Core\Settings;
use App\Core\SideGames;

/** The admin Game Rates form: "Value 1" pays "Value 2". */
final class RateController
{
    /** Rates on the form, with the bulk and motor modes that always pay the same as each one. */
    private const MODES = [
        'single_digits' => ['Single Digit', ['single_digits_bulk']],
        'jodi' => ['Jodi Digit', ['jodi_bulk', 'red_jodi', 'jodi_family']],
        'single_pana' => ['Single Pana', ['single_pana_bulk', 'sp_motor', 'sp_dp_tp', 'two_digit_pana', 'family_pana']],
        'double_pana' => ['Double Pana', ['double_pana_bulk', 'dp_motor']],
        'triple_paana' => ['Tripple Pana', []],
        'half_sangam' => ['Half Sangam', []],
        'full_sangam' => ['Full Sangam', []],
    ];

    public function index(Request $req): never
    {
        $rows = array_column(
            Database::pdo()->query('SELECT mode_key, base_amount, payout_amount FROM game_rates')->fetchAll(),
            null,
            'mode_key'
        );
        $out = [];
        foreach (self::MODES as $key => [$title]) {
            if (isset($rows[$key])) {
                $out[] = ['title' => $title] + $rows[$key];
            }
        }
        Response::ok([...$out, ...SideGames::rates('gali'), ...SideGames::rates('starline')]);
    }

    public function update(Request $req): never
    {
        $key = $req->str('mode_key');
        $body = $req->body();
        $base = is_numeric($body['base_amount'] ?? null) ? round((float) $body['base_amount'], 2) : 0.0;
        $payout = is_numeric($body['payout_amount'] ?? null) ? round((float) $body['payout_amount'], 2) : 0.0;
        if ($base < 1 || $payout <= 0 || $base > 99999999 || $payout > 99999999) {
            Response::error('Value 1 must be at least 1 and Value 2 more than 0', 422);
        }

        $side = array_column([...SideGames::rates('gali'), ...SideGames::rates('starline')], 'mode_key');
        if (in_array($key, $side, true)) {
            Settings::save('extra_rates', [$key => [$base, $payout]] + Settings::group('extra_rates'));
            Response::ok(null, 'Rate updated');
        }
        if (!isset(self::MODES[$key])) {
            Response::error('Unknown game type', 422);
        }
        $keys = [$key, ...self::MODES[$key][1]];
        $marks = implode(',', array_fill(0, count($keys), '?'));
        Database::pdo()->prepare("UPDATE game_rates SET base_amount = ?, payout_amount = ? WHERE mode_key IN ($marks)")
            ->execute([$base, $payout, ...$keys]);
        Response::ok(null, 'Rate updated');
    }
}
