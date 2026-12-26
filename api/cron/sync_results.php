<?php
declare(strict_types=1);

/**
 * 1-Minute Cron Job for syncing live markets & results from SattaAPI.
 *
 * Crontab entry on AWS EC2:
 *   * * * * * /usr/bin/php /var/www/sara777/api/cron/sync_results.php >> /var/log/sara777_sync.log 2>&1
 */

use App\Config\Env;
use App\Core\SattaSyncService;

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

if (PHP_SAPI !== 'cli') {
    $secret = Env::get('CRON_SECRET', '');
    $given = (string) ($_GET['key'] ?? '');
    if ($secret === '' || !hash_equals($secret, $given)) {
        http_response_code(403);
        header('Content-Type: application/json');
        echo json_encode(['success' => false, 'message' => 'CLI only or invalid cron key']);
        exit(1);
    }
}

try {
    $force = PHP_SAPI === 'cli' && in_array('--force', $argv ?? [], true);
    $res = SattaSyncService::sync($force);
    $line = '[' . date('Y-m-d H:i:s') . '] ' . json_encode($res, JSON_UNESCAPED_SLASHES) . PHP_EOL;
    echo $line;
} catch (Throwable $e) {
    $line = '[' . date('Y-m-d H:i:s') . '] ERROR: ' . $e->getMessage() . PHP_EOL;
    fwrite(STDERR, $line);
    exit(1);
}
