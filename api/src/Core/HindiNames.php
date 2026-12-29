<?php
declare(strict_types=1);

namespace App\Core;

/** Default Hindi names, shown until an admin saves another one for the game. */
final class HindiNames
{
    private const WORDS = [
        'KARNATAKA' => 'कर्नाटक', 'SRIDEVI' => 'श्रीदेवी', 'MILAN' => 'मिलन', 'TIME' => 'टाइम', 'BAZAR' => 'बाजार',
        'BALAJI' => 'बालाजी', 'MADHUR' => 'मधुर', 'PADMAVATHI' => 'पद्मावती', 'MADHURI' => 'माधुरी',
        'KALYAN' => 'कल्याण', 'JANTA' => 'जनता', 'PRABHAT' => 'प्रभात', 'WORLI' => 'वर्ली', 'MUMBAI' => 'मुंबई',
        'CENTRAL' => 'सेंट्रल', 'BOMBAY' => 'बॉम्बे', 'RAJDHANI' => 'राजधानी', 'MAIN' => 'मेन', 'SUPREME' => 'सुप्रीम',
        'OLD' => 'ओल्ड', 'RATAN' => 'रतन', 'KHATRI' => 'खत्री', 'MAHAKAL' => 'महाकाल', 'TARA' => 'तारा',
        'BAJRNAG' => 'बजरंग', 'BAJRANG' => 'बजरंग', 'MORNING' => 'मॉर्निंग', 'DAY' => 'डे', 'NIGHT' => 'नाईट',
    ];

    /** Null when any word of the name is unknown. */
    public static function for(string $name): ?string
    {
        $out = [];
        foreach (preg_split('/\s+/', strtoupper(trim($name))) ?: [] as $word) {
            if (!isset(self::WORDS[$word])) {
                return null;
            }
            $out[] = self::WORDS[$word];
        }
        return implode(' ', $out);
    }
}
