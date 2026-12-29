<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Database;
use App\Config\Env;

/**
 * Keeps an encrypted copy of a player's password so an admin can read it on User Details.
 * Sign-in still uses only password_hash. The key is PASSWORD_VIEW_KEY (or JWT_SECRET) in .env,
 * so a copy of the database alone does not reveal passwords.
 */
final class PasswordVault
{
    private const CIPHER = 'aes-256-gcm';

    public static function save(int $userId, string $password): void
    {
        if (!Schema::has('users.password_view')) {
            return;
        }
        $iv = random_bytes(12);
        $tag = '';
        $data = openssl_encrypt($password, self::CIPHER, self::key(), OPENSSL_RAW_DATA, $iv, $tag, (string) $userId);
        if ($data === false) {
            return;
        }
        Database::pdo()->prepare('UPDATE users SET password_view = ? WHERE id = ?')
            ->execute([base64_encode($iv . $tag . $data), $userId]);
    }

    /** The password, or null when none was captured yet or the key has changed. */
    public static function read(int $userId, ?string $stored): ?string
    {
        $raw = base64_decode((string) $stored, true);
        if ($raw === false || strlen($raw) < 29) {
            return null;
        }
        $plain = openssl_decrypt(
            substr($raw, 28),
            self::CIPHER,
            self::key(),
            OPENSSL_RAW_DATA,
            substr($raw, 0, 12),
            substr($raw, 12, 16),
            (string) $userId
        );
        return $plain === false ? null : $plain;
    }

    private static function key(): string
    {
        $secret = Env::get('PASSWORD_VIEW_KEY') ?: Env::get('JWT_SECRET', 'sara777_live_jwt_secret_key_change_in_production_2026');
        return hash_hkdf('sha256', $secret, 32, 'player-password-view');
    }
}
