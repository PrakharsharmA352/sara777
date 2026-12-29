-- Sara777 Minimal Production Schema (MySQL 8.0+ / AWS RDS)
SET NAMES utf8mb4;
SET time_zone = '+05:30';

CREATE DATABASE IF NOT EXISTS `myapp_db`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE `myapp_db`;

-- 1. Admin Console Users (kept separate from players so KPI counts stay clean)
CREATE TABLE IF NOT EXISTS `admins` (
  `id`            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name`          VARCHAR(100)    NOT NULL,
  `email`         VARCHAR(120)    NOT NULL,
  `password_hash` VARCHAR(255)    NOT NULL,
  `is_active`     TINYINT(1)      NOT NULL DEFAULT 1,
  `last_login_at` DATETIME        NULL,
  `created_at`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_admins_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. App Players
CREATE TABLE IF NOT EXISTS `users` (
  `id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name`           VARCHAR(100)    NOT NULL,
  `mobile`         VARCHAR(15)     NOT NULL,
  `email`          VARCHAR(120)    NULL,
  `password_hash`  VARCHAR(255)    NOT NULL,
  `password_view`  VARCHAR(400)    NULL,
  `logout_before` INT UNSIGNED NOT NULL DEFAULT 0,
  `deleted_at` DATETIME NULL,
  `wallet_balance` DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  `referral_code`  VARCHAR(20)     NOT NULL,
  `referred_by`    BIGINT UNSIGNED NULL,
  `can_bet`        TINYINT(1)      NOT NULL DEFAULT 1,
  `is_active`      TINYINT(1)      NOT NULL DEFAULT 1,
  `lang_code`      VARCHAR(10)     NOT NULL DEFAULT 'en_US',
  `result_alerts`  TINYINT(1)      NOT NULL DEFAULT 1,
  `last_login_at`  DATETIME        NULL,
  `created_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_mobile` (`mobile`),
  UNIQUE KEY `uq_users_referral` (`referral_code`),
  KEY `idx_users_created_at` (`created_at`),
  CONSTRAINT `chk_users_balance_nonneg` CHECK (`wallet_balance` >= 0),
  CONSTRAINT `fk_users_referred_by` FOREIGN KEY (`referred_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Player Bank & UPI Payout Methods
CREATE TABLE IF NOT EXISTS `user_bank_accounts` (
  `id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`        BIGINT UNSIGNED NOT NULL,
  `bank_name`      VARCHAR(120)    NOT NULL DEFAULT '',
  `holder_name`    VARCHAR(120)    NOT NULL DEFAULT '',
  `account_number` VARCHAR(32)     NOT NULL DEFAULT '',
  `ifsc_code`      VARCHAR(15)     NOT NULL DEFAULT '',
  `gpay_number`    VARCHAR(20)     NULL,
  `phonepe_number` VARCHAR(20)     NULL,
  `paytm_number`   VARCHAR(20)     NULL,
  `updated_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_bank_user` (`user_id`),
  CONSTRAINT `fk_bank_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Markets
CREATE TABLE IF NOT EXISTS `markets` (
  `id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name`       VARCHAR(80)     NOT NULL,
  `name_hindi` VARCHAR(120)    NULL,
  `category`   ENUM('main', 'starline', 'gali') NOT NULL DEFAULT 'main',
  `is_custom`  TINYINT(1)      NOT NULL DEFAULT 0,
  `betting_on` TINYINT(1)      NOT NULL DEFAULT 1,
  `open_saturday` TINYINT(1)   NOT NULL DEFAULT 1,
  `open_sunday` TINYINT(1)     NOT NULL DEFAULT 1,
  `deleted_at` DATETIME        NULL,
  `open_time`  TIME            NOT NULL,
  `close_time` TIME            NOT NULL,
  `is_active`  TINYINT(1)      NOT NULL DEFAULT 1,
  `sort_order` INT             NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_markets_name` (`name`),
  KEY `idx_markets_active_sort` (`is_active`, `sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Game Rates (all 18 modes)
CREATE TABLE IF NOT EXISTS `game_rates` (
  `id`            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `mode_key`      VARCHAR(40)     NOT NULL,
  `title`         VARCHAR(60)     NOT NULL,
  `min_bid`       DECIMAL(10,2)   NOT NULL DEFAULT 10.00,
  `base_amount`   DECIMAL(10,2)   NOT NULL DEFAULT 10.00,
  `payout_amount` DECIMAL(10,2)   NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_rates_mode` (`mode_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Daily Market Results & Chart History
CREATE TABLE IF NOT EXISTS `market_results` (
  `id`                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `market_id`         BIGINT UNSIGNED NOT NULL,
  `result_date`       DATE            NOT NULL,
  `open_panna`        CHAR(3)         NULL,
  `open_digit`        CHAR(1)         NULL,
  `close_digit`       CHAR(1)         NULL,
  `close_panna`       CHAR(3)         NULL,
  `open_declared_at`  DATETIME        NULL,
  `close_declared_at` DATETIME        NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_result_market_date` (`market_id`, `result_date`),
  KEY `idx_result_date` (`result_date`),
  CONSTRAINT `fk_result_market` FOREIGN KEY (`market_id`) REFERENCES `markets`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Player Bids & Settlements
CREATE TABLE IF NOT EXISTS `bids` (
  `id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`    BIGINT UNSIGNED NOT NULL,
  `market_id`  BIGINT UNSIGNED NOT NULL,
  `bid_date`   DATE            NOT NULL,
  `session`    ENUM('open', 'close', 'full') NOT NULL,
  `mode_key`   VARCHAR(40)     NOT NULL,
  `number_val` VARCHAR(20)     NOT NULL,
  `points`     DECIMAL(12,2)   NOT NULL,
  `won_amount` DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  `status`     ENUM('pending', 'won', 'lost', 'reverted') NOT NULL DEFAULT 'pending',
  `created_at` DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_bids_settlement` (`market_id`, `bid_date`, `session`, `status`),
  KEY `idx_bids_user_date` (`user_id`, `bid_date`, `created_at`),
  KEY `idx_bids_ank_report` (`bid_date`, `mode_key`, `number_val`),
  CONSTRAINT `chk_bids_points_pos` CHECK (`points` > 0),
  CONSTRAINT `fk_bids_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`),
  CONSTRAINT `fk_bids_market` FOREIGN KEY (`market_id`) REFERENCES `markets`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Deposit & Withdrawal Requests
CREATE TABLE IF NOT EXISTS `wallet_requests` (
  `id`            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`       BIGINT UNSIGNED NOT NULL,
  `type`          ENUM('deposit', 'withdraw') NOT NULL,
  `method`        VARCHAR(20)     NOT NULL,
  `amount`        DECIMAL(12,2)   NOT NULL,
  `status`        ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
  `txn_ref`       VARCHAR(100)    NULL,
  `payout_detail` VARCHAR(180)    NULL,
  `admin_note`    VARCHAR(255)    NULL,
  `created_at`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `processed_at`  DATETIME        NULL,
  PRIMARY KEY (`id`),
  KEY `idx_wallet_req_filter` (`type`, `status`, `created_at`),
  KEY `idx_wallet_req_user` (`user_id`, `type`, `created_at`),
  CONSTRAINT `chk_wallet_req_amt_pos` CHECK (`amount` > 0),
  CONSTRAINT `fk_wallet_req_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Immutable PassBook Ledger
CREATE TABLE IF NOT EXISTS `wallet_transactions` (
  `id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`        BIGINT UNSIGNED NOT NULL,
  `direction`      ENUM('credit', 'debit') NOT NULL,
  `source`         ENUM('deposit', 'withdraw', 'withdraw_refund', 'bid', 'win', 'bid_revert', 'admin', 'referral') NOT NULL,
  `reference_id`   BIGINT UNSIGNED NULL,
  `amount`         DECIMAL(12,2)   NOT NULL,
  `balance_before` DECIMAL(12,2)   NOT NULL,
  `balance_after`  DECIMAL(12,2)   NOT NULL,
  `remark`         VARCHAR(180)    NOT NULL,
  `created_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_ledger_user_date` (`user_id`, `created_at`),
  CONSTRAINT `chk_ledger_amt_pos` CHECK (`amount` > 0),
  CONSTRAINT `fk_ledger_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. App Settings & Notifications
CREATE TABLE IF NOT EXISTS `app_settings` (
  `setting_key` VARCHAR(60) NOT NULL,
  `value_json`  JSON        NOT NULL,
  `updated_at`  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- `slider_images` is created, with its starting banners, by SliderController on first use.

CREATE TABLE IF NOT EXISTS `notifications` (
  `id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`    BIGINT UNSIGNED NULL,
  `title`      VARCHAR(140)    NOT NULL,
  `body`       TEXT            NOT NULL,
  `created_at` DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_notif_user_date` (`user_id`, `created_at`),
  CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
