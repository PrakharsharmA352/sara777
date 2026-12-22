<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Env;
use RuntimeException;

/**
 * Dependency-free HS256 JWT implementation with timing-safe verification.
 */
final class Jwt
{
    public static function encode(int $subjectId, string $role, int $ttlSeconds): string
    {
        $secret = self::secret();
        $now = time();
        $header = self::b64UrlEncode(json_encode(['alg' => 'HS256', 'typ' => 'JWT'], JSON_THROW_ON_ERROR));
        $payload = self::b64UrlEncode(json_encode([
            'sub' => $subjectId,
            'role' => $role,
            'iat' => $now,
            'exp' => $now + $ttlSeconds,
        ], JSON_THROW_ON_ERROR));

        $signature = self::b64UrlEncode(hash_hmac('sha256', "$header.$payload", $secret, true));
        return "$header.$payload.$signature";
    }

    public static function decode(string $token): array
    {
        $parts = explode('.', $token);
        if (count($parts) !== 3) {
            throw new RuntimeException('Malformed token');
        }
        [$headerB64, $payloadB64, $sigB64] = $parts;

        $expectedSig = self::b64UrlEncode(hash_hmac('sha256', "$headerB64.$payloadB64", self::secret(), true));
        if (!hash_equals($expectedSig, $sigB64)) {
            throw new RuntimeException('Invalid token signature');
        }

        $payload = json_decode(self::b64UrlDecode($payloadB64), true);
        if (!is_array($payload) || !isset($payload['sub'], $payload['role'], $payload['exp'])) {
            throw new RuntimeException('Invalid token payload');
        }
        if ((int) $payload['exp'] < time()) {
            throw new RuntimeException('Token expired');
        }
        return $payload;
    }

    private static function secret(): string
    {
        $secret = Env::get('JWT_SECRET', 'sara777_live_jwt_secret_key_change_in_production_2026');
        if ($secret === '' || strlen($secret) < 16) {
            throw new RuntimeException('JWT_SECRET must be configured (min 16 chars)');
        }
        return $secret;
    }

    private static function b64UrlEncode(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }

    private static function b64UrlDecode(string $data): string
    {
        $pad = strlen($data) % 4;
        if ($pad > 0) {
            $data .= str_repeat('=', 4 - $pad);
        }
        $decoded = base64_decode(strtr($data, '-_', '+/'), true);
        if ($decoded === false) {
            throw new RuntimeException('Invalid base64 payload');
        }
        return $decoded;
    }
}
