<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Env;

final class Response
{
    public static function applyCors(): void
    {
        $allowed = Env::get('CORS_ALLOWED_ORIGINS', '*');
        $origin = $_SERVER['HTTP_ORIGIN'] ?? '*';

        if ($allowed === '*') {
            header('Access-Control-Allow-Origin: *');
        } else {
            $list = array_map('trim', explode(',', $allowed));
            if (in_array($origin, $list, true)) {
                header('Access-Control-Allow-Origin: ' . $origin);
                header('Vary: Origin');
            }
        }
        header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
        header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');
        header('Access-Control-Max-Age: 86400');
    }

    public static function json(bool $success, string $message, mixed $data = null, int $status = 200): never
    {
        self::applyCors();
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        $payload = [
            'success' => $success,
            'message' => $message,
            'data' => $data,
        ];
        echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        exit;
    }

    public static function ok(mixed $data = null, string $message = 'OK', int $status = 200): never
    {
        self::json(true, $message, $data, $status);
    }

    public static function error(string $message, int $status = 400, mixed $data = null): never
    {
        self::json(false, $message, $data, $status);
    }
}
