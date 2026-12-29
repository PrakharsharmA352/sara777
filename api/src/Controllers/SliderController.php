<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\Request;
use App\Core\Response;
use App\Core\Settings;
use PDO;
use PDOException;

/** Banner images managed from Settings > Slider Images. Kept in MySQL, so no writable folder is needed. */
final class SliderController
{
    private const MAX_BYTES = 5 * 1024 * 1024;
    private const TYPES = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'];

    public function index(Request $req): never
    {
        $rows = self::table()->query(
            'SELECT id, image_url, display_order, is_active, created_at FROM slider_images ORDER BY display_order, id'
        )->fetchAll();
        Response::ok(array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'image' => self::path($r),
            'display_order' => (int) $r['display_order'],
            'is_active' => (int) $r['is_active'] === 1,
            'created_at' => $r['created_at'],
        ], $rows));
    }

    public function create(Request $req): never
    {
        $file = $_FILES['image'] ?? null;
        $error = $file['error'] ?? UPLOAD_ERR_NO_FILE;
        if ($error === UPLOAD_ERR_INI_SIZE || $error === UPLOAD_ERR_FORM_SIZE) {
            Response::error('Image is too large', 413);
        }
        if ($error !== UPLOAD_ERR_OK || !is_uploaded_file($file['tmp_name'])) {
            Response::error('Choose an image to upload', 422);
        }
        if ($file['size'] > self::MAX_BYTES) {
            Response::error('Image must be smaller than 5 MB', 422);
        }
        $info = @getimagesize($file['tmp_name']);
        if ($info === false || !in_array($info['mime'], self::TYPES, true)) {
            Response::error('Only JPG, PNG, GIF or WEBP images are allowed', 422);
        }
        $orderText = trim((string) ($_POST['display_order'] ?? ''));
        if ($orderText !== '' && !ctype_digit($orderText)) {
            Response::error('Display order must be a number', 422);
        }

        $pdo = self::table();
        $order = $orderText !== ''
            ? (int) $orderText
            : (int) $pdo->query('SELECT COALESCE(MAX(display_order), 0) + 1 FROM slider_images')->fetchColumn();
        self::insert($pdo, $info['mime'], (string) file_get_contents($file['tmp_name']), null, $order, true);
        Response::ok(['id' => (int) $pdo->lastInsertId()], 'Slider image added', 201);
    }

    public function toggle(Request $req, array $params): never
    {
        self::table()->prepare('UPDATE slider_images SET is_active = 1 - is_active WHERE id = ?')
            ->execute([(int) $params['id']]);
        Response::ok(null, 'Slider image updated');
    }

    public function delete(Request $req, array $params): never
    {
        self::table()->prepare('DELETE FROM slider_images WHERE id = ?')->execute([(int) $params['id']]);
        Response::ok(null, 'Slider image deleted');
    }

    /** Public: the image file itself. */
    public function image(Request $req, array $params): never
    {
        $st = self::table()->prepare('SELECT mime, image FROM slider_images WHERE id = ? AND image IS NOT NULL');
        $st->execute([(int) $params['id']]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Image not found', 404);
        }
        Response::applyCors();
        header('Content-Type: ' . $row['mime']);
        header('Content-Length: ' . strlen($row['image']));
        header('X-Content-Type-Options: nosniff');
        header('Cache-Control: public, max-age=86400');
        echo $row['image'];
        exit;
    }

    /** Active images in display order: paths under the API base URL, or full URLs. */
    public static function activeImages(): array
    {
        $rows = self::table()->query(
            'SELECT id, image_url FROM slider_images WHERE is_active = 1 ORDER BY display_order, id'
        )->fetchAll();
        return array_map(self::path(...), $rows);
    }

    private static function path(array $row): string
    {
        return (string) ($row['image_url'] ?? "/sliders/{$row['id']}/image");
    }

    private static function insert(PDO $pdo, ?string $mime, ?string $image, ?string $url, int $order, bool $active): void
    {
        $st = $pdo->prepare(
            'INSERT INTO slider_images (mime, image, image_url, display_order, is_active) VALUES (?, ?, ?, ?, ?)'
        );
        $st->bindValue(1, $mime);
        $st->bindValue(2, $image, $image === null ? PDO::PARAM_NULL : PDO::PARAM_LOB);
        $st->bindValue(3, $url);
        $st->bindValue(4, $order, PDO::PARAM_INT);
        $st->bindValue(5, (int) $active, PDO::PARAM_INT);
        $st->execute();
    }

    /** The connection, after making sure the table exists (an existing server has no migration step). */
    private static function table(): PDO
    {
        $pdo = Database::pdo();
        try {
            $pdo->query('SELECT 1 FROM slider_images LIMIT 1')->fetchAll();
            return $pdo;
        } catch (PDOException $e) {
            if ($e->getCode() !== '42S02') {
                throw $e;
            }
        }

        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS slider_images (
               id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
               mime          VARCHAR(40)     NULL,
               image         MEDIUMBLOB      NULL,
               image_url     VARCHAR(500)    NULL,
               display_order INT             NOT NULL DEFAULT 0,
               is_active     TINYINT(1)      NOT NULL DEFAULT 1,
               created_at    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
               PRIMARY KEY (id)
             ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
        // First run: the starting banners, then any image URLs saved by the older slider page.
        $dir = dirname(__DIR__, 2) . '/database/sliders';
        $order = 0;
        foreach (['direct-deposit.jpg' => false, 'holiday.jpg' => true] as $name => $active) {
            if (is_file("$dir/$name")) {
                self::insert($pdo, 'image/jpeg', (string) file_get_contents("$dir/$name"), null, ++$order, $active);
            }
        }
        foreach (Settings::group('sliders')['images'] ?? [] as $url) {
            self::insert($pdo, null, null, (string) $url, ++$order, true);
        }
        return $pdo;
    }
}
