<?php
declare(strict_types=1);

namespace App\Core;

use App\Config\Database;
use Throwable;

/** Adds columns introduced after the first release, because existing servers have no migration step. */
final class Schema
{
    private const COLUMNS = [
        'users.password_view' => 'ALTER TABLE users ADD COLUMN password_view VARCHAR(400) NULL AFTER password_hash',
        'users.logout_before' => 'ALTER TABLE users ADD COLUMN logout_before INT UNSIGNED NOT NULL DEFAULT 0',
        'users.deleted_at' => 'ALTER TABLE users ADD COLUMN deleted_at DATETIME NULL',
        'markets.category' => "ALTER TABLE markets ADD COLUMN category ENUM('main', 'starline', 'gali') NOT NULL DEFAULT 'main'",
        'markets.is_custom' => 'ALTER TABLE markets ADD COLUMN is_custom TINYINT(1) NOT NULL DEFAULT 0',
        'markets.betting_on' => 'ALTER TABLE markets ADD COLUMN betting_on TINYINT(1) NOT NULL DEFAULT 1',
        'markets.open_saturday' => 'ALTER TABLE markets ADD COLUMN open_saturday TINYINT(1) NOT NULL DEFAULT 1',
        'markets.open_sunday' => 'ALTER TABLE markets ADD COLUMN open_sunday TINYINT(1) NOT NULL DEFAULT 1',
        'markets.deleted_at' => 'ALTER TABLE markets ADD COLUMN deleted_at DATETIME NULL',
        'markets.name_hindi' => 'ALTER TABLE markets ADD COLUMN name_hindi VARCHAR(120) NULL AFTER name',
    ];

    /** @var array<string, bool> */
    private static array $ready = [];

    /** True when "table.column" exists, adding it if needed. Never throws, so logins keep working without it. */
    public static function has(string $column): bool
    {
        return self::$ready[$column] ??= self::add($column);
    }

    /** Adds every column the admin's game forms write. */
    public static function hasGameColumns(): bool
    {
        foreach (['category', 'is_custom', 'betting_on', 'open_saturday', 'open_sunday', 'deleted_at'] as $name) {
            if (!self::has("markets.$name")) {
                return false;
            }
        }
        return true;
    }

    private static function add(string $column): bool
    {
        [$table, $name] = explode('.', $column);
        $exists = static function () use ($table, $name): bool {
            $st = Database::pdo()->prepare(
                'SELECT 1 FROM information_schema.columns
                 WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?'
            );
            $st->execute([$table, $name]);
            return (bool) $st->fetchColumn();
        };
        try {
            if ($exists()) {
                return true;
            }
            Database::pdo()->exec(self::COLUMNS[$column]);
            return true;
        } catch (Throwable $e) {
            error_log("Could not add $column: " . $e->getMessage());
            try {
                return $exists(); // another request may have added it first
            } catch (Throwable) {
                return false;
            }
        }
    }
}
