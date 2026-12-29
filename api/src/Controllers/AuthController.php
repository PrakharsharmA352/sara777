<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Config\Env;
use App\Core\Jwt;
use App\Core\LedgerService;
use App\Core\PasswordVault;
use App\Core\Request;
use App\Core\Response;
use App\Core\Settings;
use PDO;

final class AuthController
{
    public function register(Request $req): never
    {
        $name = $req->str('name');
        $mobile = preg_replace('/\D+/', '', $req->str('mobile')) ?? '';
        $password = $req->str('password');
        $refInput = strtoupper($req->str('referral_code'));

        if ($name === '' || !preg_match('/^\d{10,15}$/', $mobile)) {
            Response::error('Valid name and 10-digit mobile number are required', 422);
        }
        if (strlen($password) < 4) {
            Response::error('Password must be at least 4 characters', 422);
        }

        $pdo = Database::pdo();
        $exists = $pdo->prepare('SELECT id FROM users WHERE mobile = ? LIMIT 1');
        $exists->execute([$mobile]);
        if ($exists->fetch()) {
            Response::error('Mobile number already registered', 409);
        }

        $referredBy = null;
        if ($refInput !== '') {
            $refSt = $pdo->prepare('SELECT id FROM users WHERE referral_code = ? LIMIT 1');
            $refSt->execute([$refInput]);
            $refRow = $refSt->fetch();
            if ($refRow) {
                $referredBy = (int) $refRow['id'];
            }
        }

        $code = 'SARA' . strtoupper(substr(bin2hex(random_bytes(3)), 0, 5));
        $hash = password_hash($password, PASSWORD_BCRYPT);

        $bonus = round(Settings::number(Settings::group('main'), 'welcome_bonus'), 2);
        $userId = Database::transaction(
            static function (PDO $tx) use ($name, $mobile, $hash, $code, $referredBy, $bonus): int {
                $tx->prepare(
                    'INSERT INTO users (name, mobile, password_hash, referral_code, referred_by, last_login_at)
                     VALUES (?, ?, ?, ?, ?, NOW())'
                )->execute([$name, $mobile, $hash, $code, $referredBy]);
                $id = (int) $tx->lastInsertId();
                if ($bonus > 0) {
                    // "referral" is the ledger's promotional source; "admin" would count as funds added by hand.
                    LedgerService::apply($tx, $id, 'credit', 'referral', $bonus, 'Welcome bonus');
                }
                return $id;
            }
        );
        PasswordVault::save($userId, $password);

        $token = Jwt::encode($userId, 'user', Env::int('JWT_EXPIRY_SECONDS', 604800));
        Response::ok([
            'token' => $token,
            'user' => [
                'id' => $userId,
                'name' => $name,
                'mobile' => $mobile,
                'wallet_balance' => max($bonus, 0.0),
                'referral_code' => $code,
            ],
        ], 'Registration successful', 201);
    }

    public function login(Request $req): never
    {
        $mobile = preg_replace('/\D+/', '', $req->str('mobile')) ?? '';
        $password = $req->str('password');

        if ($mobile === '' || $password === '') {
            Response::error('Mobile and password are required', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM users WHERE mobile = ? LIMIT 1');
        $st->execute([$mobile]);
        $user = $st->fetch();

        if (!$user || !password_verify($password, (string) $user['password_hash'])) {
            Response::error('Invalid mobile number or password', 401);
        }
        if ((int) $user['is_active'] !== 1) {
            Response::error('Your account has been suspended. Contact support.', 403);
        }

        $pdo->prepare('UPDATE users SET last_login_at = NOW() WHERE id = ?')->execute([(int) $user['id']]);
        // Accounts from before the admin could see passwords get their copy here.
        if (PasswordVault::read((int) $user['id'], $user['password_view'] ?? null) !== $password) {
            PasswordVault::save((int) $user['id'], $password);
        }
        $token = Jwt::encode((int) $user['id'], 'user', Env::int('JWT_EXPIRY_SECONDS', 604800));

        Response::ok([
            'token' => $token,
            'user' => [
                'id' => (int) $user['id'],
                'name' => $user['name'],
                'mobile' => $user['mobile'],
                'email' => $user['email'],
                'wallet_balance' => (float) $user['wallet_balance'],
                'referral_code' => $user['referral_code'],
                'can_bet' => (int) $user['can_bet'] === 1,
                'lang_code' => $user['lang_code'],
                'result_alerts' => (int) $user['result_alerts'] === 1,
            ],
        ], 'Login successful');
    }

    public function adminLogin(Request $req): never
    {
        $email = strtolower($req->str('email'));
        $password = $req->str('password');

        if ($email === '' || $password === '') {
            Response::error('Email and password are required', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM admins WHERE email = ? LIMIT 1');
        $st->execute([$email]);
        $admin = $st->fetch();

        if (!$admin || !password_verify($password, (string) $admin['password_hash'])) {
            Response::error('Invalid admin credentials', 401);
        }
        if ((int) $admin['is_active'] !== 1) {
            Response::error('Admin account is inactive', 403);
        }

        $pdo->prepare('UPDATE admins SET last_login_at = NOW() WHERE id = ?')->execute([(int) $admin['id']]);
        $token = Jwt::encode((int) $admin['id'], 'admin', Env::int('ADMIN_JWT_EXPIRY_SECONDS', 43200));

        Response::ok([
            'token' => $token,
            'admin' => [
                'id' => (int) $admin['id'],
                'name' => $admin['name'],
                'email' => $admin['email'],
            ],
        ], 'Admin login successful');
    }

    public function me(Request $req, array $params, array $user): never
    {
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT id, name, mobile, email, wallet_balance, referral_code, can_bet, lang_code, result_alerts, created_at
             FROM users WHERE id = ? LIMIT 1'
        );
        $st->execute([(int) $user['id']]);
        $row = $st->fetch();
        Response::ok($row);
    }

    public function updateProfile(Request $req, array $params, array $user): never
    {
        $name = $req->str('name');
        $email = $req->str('email');
        if ($name === '') {
            Response::error('Name is required', 422);
        }
        if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            Response::error('Invalid email format', 422);
        }

        $pdo = Database::pdo();
        $pdo->prepare('UPDATE users SET name = ?, email = ? WHERE id = ?')
            ->execute([$name, $email !== '' ? $email : null, (int) $user['id']]);

        Response::ok(['name' => $name, 'email' => $email], 'Profile updated');
    }

    public function changePassword(Request $req, array $params, array $user): never
    {
        $newPass = $req->str('new_password');
        $confirm = $req->str('confirm_password');

        if (strlen($newPass) < 4) {
            Response::error('Password must be at least 4 characters', 422);
        }
        if ($confirm !== '' && $newPass !== $confirm) {
            Response::error('Passwords do not match', 422);
        }

        $hash = password_hash($newPass, PASSWORD_BCRYPT);
        Database::pdo()->prepare('UPDATE users SET password_hash = ? WHERE id = ?')
            ->execute([$hash, (int) $user['id']]);
        PasswordVault::save((int) $user['id'], $newPass);

        Response::ok(null, 'Password updated successfully');
    }

    public function updatePreferences(Request $req, array $params, array $user): never
    {
        $body = $req->body();
        $lang = isset($body['lang_code']) ? trim((string) $body['lang_code']) : null;
        $alerts = isset($body['result_alerts']) ? ((bool) $body['result_alerts'] ? 1 : 0) : null;

        $pdo = Database::pdo();
        if ($lang !== null && $lang !== '') {
            $pdo->prepare('UPDATE users SET lang_code = ? WHERE id = ?')->execute([$lang, (int) $user['id']]);
        }
        if ($alerts !== null) {
            $pdo->prepare('UPDATE users SET result_alerts = ? WHERE id = ?')->execute([$alerts, (int) $user['id']]);
        }

        Response::ok(null, 'Preferences saved');
    }
}
