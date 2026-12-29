<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Database;
use Throwable;

final class Router
{
    /** @var array<int, array{method: string, pattern: string, handler: callable, authRole: ?string}> */
    private array $routes = [];

    public function add(string $method, string $path, callable $handler, ?string $authRole = null): void
    {
        $regex = preg_replace('#\{([a-zA-Z_][a-zA-Z0-9_]*)\}#', '(?P<$1>[^/]+)', $path);
        $this->routes[] = [
            'method' => strtoupper($method),
            'pattern' => '#^' . $regex . '$#',
            'handler' => $handler,
            'authRole' => $authRole,
        ];
    }

    public function dispatch(Request $req): never
    {
        if ($req->method() === 'OPTIONS') {
            Response::ok(null, 'Preflight', 204);
        }

        $method = $req->method();
        $path = $req->path();

        foreach ($this->routes as $route) {
            if ($route['method'] !== $method) {
                continue;
            }
            if (!preg_match($route['pattern'], $path, $matches)) {
                continue;
            }

            $params = array_filter($matches, 'is_string', ARRAY_FILTER_USE_KEY);
            $auth = null;
            if ($route['authRole'] !== null) {
                $auth = $this->authenticate($req, $route['authRole']);
            }
            ($route['handler'])($req, $params, $auth);
            exit;
        }

        Response::error('Route not found: ' . $method . ' ' . $path, 404);
    }

    private function authenticate(Request $req, string $requiredRole): array
    {
        $token = $req->bearerToken();
        if ($token === null) {
            Response::error('Authorization bearer token required', 401);
        }

        try {
            $claims = Jwt::decode($token);
        } catch (Throwable $e) {
            Response::error($e->getMessage(), 401);
        }

        if ($claims['role'] !== $requiredRole) {
            Response::error('Forbidden for this role', 403);
        }

        $pdo = Database::pdo();
        if ($requiredRole === 'admin') {
            $st = $pdo->prepare('SELECT id, name, email, is_active FROM admins WHERE id = ? LIMIT 1');
            $st->execute([(int) $claims['sub']]);
            $admin = $st->fetch();
            if (!$admin || (int) $admin['is_active'] !== 1) {
                Response::error('Admin account disabled or not found', 401);
            }
            return $admin;
        }

        $st = $pdo->prepare('SELECT * FROM users WHERE id = ? LIMIT 1');
        $st->execute([(int) $claims['sub']]);
        $user = $st->fetch();
        if (!$user || (int) $user['is_active'] !== 1) {
            Response::error('User account blocked or not found', 401);
        }
        if ((int) ($claims['iat'] ?? 0) < (int) ($user['logout_before'] ?? 0)) {
            Response::error('You have been logged out. Please log in again.', 401);
        }
        return array_intersect_key($user, array_flip(['id', 'name', 'mobile', 'wallet_balance', 'can_bet', 'is_active']));
    }
}
