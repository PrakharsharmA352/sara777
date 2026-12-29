<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Config\Database;
use App\Core\Request;
use App\Core\Response;
use App\Core\Schema;

/** Logout Now and Delete Account on the admin's User Details page. */
final class AccountAdminController
{
    /** Ends every session the player has open; they can log in again. */
    public function logout(Request $req, array $params): never
    {
        $this->update('users.logout_before', 'UPDATE users SET logout_before = UNIX_TIMESTAMP() WHERE id = ?', $params);
        Response::ok(null, 'User logged out');
    }

    /** Blocks the account and hides it from the lists. Its bids and wallet history stay for the reports. */
    public function delete(Request $req, array $params): never
    {
        $this->update('users.deleted_at', 'UPDATE users SET deleted_at = NOW(), is_active = 0 WHERE id = ?', $params);
        Response::ok(null, 'User deleted');
    }

    private function update(string $column, string $sql, array $params): void
    {
        if (!Schema::has($column)) {
            Response::error('The database could not be updated for this action', 500);
        }
        $id = (int) ($params['id'] ?? 0);
        $st = Database::pdo()->prepare('SELECT 1 FROM users WHERE id = ?');
        $st->execute([$id]);
        if (!$st->fetchColumn()) {
            Response::error('User not found', 404);
        }
        Database::pdo()->prepare($sql)->execute([$id]);
    }
}
