<?php
declare(strict_types=1);

use App\Config\Env;
use App\Controllers\AccountAdminController;
use App\Controllers\AdminController;
use App\Controllers\AuthController;
use App\Controllers\BidAdminController;
use App\Controllers\BidController;
use App\Controllers\GameAdminController;
use App\Controllers\MarketController;
use App\Controllers\RateController;
use App\Controllers\SliderController;
use App\Controllers\WalletController;
use App\Core\Request;
use App\Core\Response;
use App\Core\Router;

// Simple PSR-4 autoloader for App\* classes (no Composer dependency required)
spl_autoload_register(static function (string $class): void {
    $prefix = 'App\\';
    if (!str_starts_with($class, $prefix)) {
        return;
    }
    $rel = str_replace('\\', '/', substr($class, strlen($prefix)));
    $file = dirname(__DIR__) . '/src/' . $rel . '.php';
    if (is_file($file)) {
        require_once $file;
    }
});

Env::load(dirname(__DIR__) . '/.env');
date_default_timezone_set(Env::get('APP_TIMEZONE', 'Asia/Kolkata'));

set_exception_handler(static function (Throwable $e): void {
    $debug = Env::bool('APP_DEBUG', false);
    $msg = $debug ? $e->getMessage() : 'Internal server error';
    Response::error($msg, 500);
});

$router = new Router();
$auth = new AuthController();
$market = new MarketController();
$bid = new BidController();
$wallet = new WalletController();
$admin = new AdminController();
$slider = new SliderController();
$rate = new RateController();
$bidAdmin = new BidAdminController();
$gameAdmin = new GameAdminController();
$account = new AccountAdminController();

// Health Check (matches https://sara777.work/api/v1/health)
$router->add('GET', '/v1/health', static fn() => Response::ok(['service' => 'Sara777 API', 'time' => date(DATE_ATOM)]));

// Public Auth Routes
$router->add('POST', '/v1/auth/register', [$auth, 'register']);
$router->add('POST', '/v1/auth/login', [$auth, 'login']);
$router->add('POST', '/v1/admin/login', [$auth, 'adminLogin']);

// Public App Data Routes
$router->add('GET', '/v1/markets', [$market, 'index']);
$router->add('GET', '/v1/markets/{id}/chart', [$market, 'chart']);
$router->add('GET', '/v1/rates', [$market, 'rates']);
$router->add('GET', '/v1/settings', [$market, 'settings']);
$router->add('GET', '/v1/notifications', [$market, 'notifications']);
$router->add('GET', '/v1/sliders/{id}/image', [$slider, 'image']);

// Protected Player Routes (JWT role: user)
$router->add('GET', '/v1/auth/me', [$auth, 'me'], 'user');
$router->add('PUT', '/v1/auth/profile', [$auth, 'updateProfile'], 'user');
$router->add('POST', '/v1/auth/change-password', [$auth, 'changePassword'], 'user');
$router->add('PUT', '/v1/auth/preferences', [$auth, 'updatePreferences'], 'user');

$router->add('POST', '/v1/bids', [$bid, 'placeBids'], 'user');
$router->add('GET', '/v1/bids/history', [$bid, 'history'], 'user');

$router->add('GET', '/v1/wallet/passbook', [$wallet, 'passbook'], 'user');
$router->add('GET', '/v1/wallet/bank-details', [$wallet, 'getBankDetails'], 'user');
$router->add('PUT', '/v1/wallet/bank-details', [$wallet, 'saveBankDetails'], 'user');
$router->add('POST', '/v1/wallet/deposit-request', [$wallet, 'depositRequest'], 'user');
$router->add('POST', '/v1/wallet/withdraw-request', [$wallet, 'withdrawRequest'], 'user');
$router->add('GET', '/v1/wallet/requests', [$wallet, 'requests'], 'user');

// Protected Admin Console Routes (JWT role: admin)
$router->add('GET', '/v1/admin/dashboard', [$admin, 'dashboard'], 'admin');
$router->add('POST', '/v1/admin/change-password', [$admin, 'changeAdminPassword'], 'admin');
$router->add('GET', '/v1/admin/users', [$admin, 'users'], 'admin');
$router->add('GET', '/v1/admin/users/{id}', [$admin, 'userDetail'], 'admin');
$router->add('PATCH', '/v1/admin/users/{id}/toggle', [$admin, 'toggleUser'], 'admin');
$router->add('POST', '/v1/admin/users/{id}/adjust-balance', [$admin, 'adjustBalance'], 'admin');
$router->add('POST', '/v1/admin/users/{id}/change-password', [$admin, 'changeUserPassword'], 'admin');

$router->add('GET', '/v1/admin/markets', [$admin, 'listMarkets'], 'admin');
$router->add('POST', '/v1/admin/markets', [$admin, 'saveMarket'], 'admin');
$router->add('DELETE', '/v1/admin/markets/{id}', [$gameAdmin, 'delete'], 'admin');
$router->add('PATCH', '/v1/admin/markets/{id}/betting', [$gameAdmin, 'setBetting'], 'admin');
$router->add('POST', '/v1/admin/results/jodi', [$gameAdmin, 'declareJodi'], 'admin');
$router->add('DELETE', '/v1/admin/results/jodi/{id}/{date}', [$gameAdmin, 'deleteJodi'], 'admin');
$router->add('POST', '/v1/admin/users/{id}/logout', [$account, 'logout'], 'admin');
$router->add('DELETE', '/v1/admin/users/{id}', [$account, 'delete'], 'admin');
$router->add('DELETE', '/v1/admin/notifications/{id}', [$admin, 'deleteNotification'], 'admin');
$router->add('GET', '/v1/admin/rates', [$rate, 'index'], 'admin');
$router->add('PUT', '/v1/admin/rates', [$rate, 'update'], 'admin');
$router->add('PUT', '/v1/admin/bids/{id}', [$bidAdmin, 'update'], 'admin');
$router->add('DELETE', '/v1/admin/bids/{id}', [$bidAdmin, 'delete'], 'admin');

$router->add('GET', '/v1/admin/results', [$admin, 'results'], 'admin');
$router->add('GET', '/v1/admin/results/pending-overdue', [$admin, 'pendingOverdueResults'], 'admin');
$router->add('POST', '/v1/admin/results/declare', [$admin, 'declareResult'], 'admin');
$router->add('POST', '/v1/admin/results/revert', [$admin, 'revertBids'], 'admin');

$router->add('GET', '/v1/admin/wallet-requests', [$admin, 'walletRequests'], 'admin');
$router->add('POST', '/v1/admin/wallet-requests/{id}/process', [$admin, 'processWalletRequest'], 'admin');

$router->add('GET', '/v1/admin/reports/bids', [$admin, 'bidReport'], 'admin');
$router->add('GET', '/v1/admin/reports/winning-prediction', [$admin, 'winningPrediction'], 'admin');
$router->add('GET', '/v1/admin/settings', [$admin, 'settings'], 'admin');
$router->add('PUT', '/v1/admin/settings', [$admin, 'updateSetting'], 'admin');
$router->add('GET', '/v1/admin/sliders', [$slider, 'index'], 'admin');
$router->add('POST', '/v1/admin/sliders', [$slider, 'create'], 'admin');
$router->add('PATCH', '/v1/admin/sliders/{id}/toggle', [$slider, 'toggle'], 'admin');
$router->add('DELETE', '/v1/admin/sliders/{id}', [$slider, 'delete'], 'admin');
$router->add('POST', '/v1/admin/notifications', [$admin, 'sendNotification'], 'admin');
$router->add('GET', '/v1/admin/satta-sync/status', [$admin, 'sattaSyncStatus'], 'admin');
$router->add('PUT', '/v1/admin/satta-sync/config', [$admin, 'sattaSyncConfig'], 'admin');
$router->add('POST', '/v1/admin/satta-sync/run', [$admin, 'sattaSyncRun'], 'admin');

$router->dispatch(new Request());
