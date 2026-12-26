USE `myapp_db`;

-- Default Admin Account (initial password: password — change immediately on first login!)
INSERT INTO `admins` (`name`, `email`, `password_hash`)
VALUES ('Super Admin', 'admin@sara777.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi')
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`);

-- Initial Markets (matching Sara777 app)
INSERT INTO `markets` (`name`, `open_time`, `close_time`, `is_active`, `sort_order`) VALUES
('KARNATAKA DAY',     '10:00:00', '11:00:00', 1, 1),
('SRIDEVI MORNING',   '10:10:00', '11:10:00', 1, 2),
('MILAN MORNING',     '10:30:00', '11:30:00', 1, 3),
('WORLI MUMBAI DAY',  '11:00:00', '12:00:00', 1, 4),
('KALYAN MORNING',    '11:59:00', '12:59:00', 1, 5),
('JANTA MORNING',     '13:00:00', '14:00:00', 1, 6),
('TIME BAZAR',        '13:05:00', '14:05:00', 1, 7),
('PRABHAT',           '13:25:00', '15:05:00', 1, 8),
('MADHUR DAY',        '13:30:00', '14:30:00', 1, 9),
('MILAN DAY',         '15:00:00', '17:00:00', 1, 10),
('RAJDHANI DAY',      '15:10:00', '17:10:00', 1, 11),
('KALYAN',            '16:00:00', '18:00:00', 1, 12),
('SRIDEVI NIGHT',     '19:00:00', '20:00:00', 1, 13),
('MADHUR NIGHT',      '20:30:00', '22:30:00', 1, 14),
('MILAN NIGHT',       '21:00:00', '23:00:00', 1, 15),
('KALYAN NIGHT',      '21:25:00', '23:25:00', 1, 16),
('RAJDHANI NIGHT',    '21:30:00', '23:45:00', 1, 17),
('MAIN BAZAR',        '21:40:00', '23:59:00', 1, 18)
ON DUPLICATE KEY UPDATE `open_time` = VALUES(`open_time`), `close_time` = VALUES(`close_time`);

-- All 18 Game Mode Rates
INSERT INTO `game_rates` (`mode_key`, `title`, `min_bid`, `base_amount`, `payout_amount`) VALUES
('single_digits',      'Single Digit',       10.00, 10.00, 95.00),
('single_digits_bulk', 'Single Digit Bulk',  10.00, 10.00, 95.00),
('jodi',               'Jodi Digit',         10.00, 10.00, 950.00),
('jodi_bulk',          'Jodi Bulk',          10.00, 10.00, 950.00),
('single_pana',        'Single Paana',       10.00, 10.00, 1500.00),
('single_pana_bulk',   'Single Pana Bulk',   10.00, 10.00, 1500.00),
('double_pana',        'Double Paana',       10.00, 10.00, 3000.00),
('double_pana_bulk',   'Double Pana Bulk',   10.00, 10.00, 3000.00),
('triple_paana',       'Triple Paana',       10.00, 10.00, 9000.00),
('sp_motor',           'SP Motor',           10.00, 10.00, 1500.00),
('dp_motor',           'DP Motor',           10.00, 10.00, 3000.00),
('sp_dp_tp',           'SP DP TP',           10.00, 10.00, 1500.00),
('red_jodi',           'Red Jodi',           10.00, 10.00, 950.00),
('two_digit_pana',     'Two Digit Pana',     10.00, 10.00, 1500.00),
('half_sangam',        'Half Sangam',        10.00, 10.00, 10000.00),
('full_sangam',        'Full Sangam',        10.00, 10.00, 100000.00),
('family_pana',        'Family Pana',        10.00, 10.00, 1500.00),
('jodi_family',        'Jodi Family',        10.00, 10.00, 950.00)
ON DUPLICATE KEY UPDATE `payout_amount` = VALUES(`payout_amount`);

-- Initial App Settings
INSERT INTO `app_settings` (`setting_key`, `value_json`) VALUES
('main', JSON_OBJECT(
  'app_name', 'Sara777',
  'min_deposit', 1,
  'bonus_min_deposit', 2000,
  'bonus_percent', 5,
  'min_withdraw', 1000,
  'withdraw_open_time', '12:00 PM',
  'withdraw_close_time', '04:00 PM',
  'withdraw_closed_days', JSON_ARRAY('Sunday'),
  'marquee_text', 'WELCOME TO SARA777 - PLAY YOUR FAVOURITE GAMES!',
  'withdraw_marquee', 'MINIMUM WITHDRAWAL 1000/-   SUNDAY OFF   WITHDRAWAL TIME 12PM TO 4PM',
  'upi_id', '3086866a@bandhan'
)),
('contact', JSON_OBJECT(
  'whatsapp_home', '9828107443',
  'whatsapp_support', '8824143770',
  'call_number', '8824143770',
  'email', 'support@sara777.com',
  'youtube_url', 'https://www.youtube.com'
)),
('how_to_play', JSON_OBJECT(
  'steps', JSON_ARRAY(
    'Download our application from Google Play Store or from our official website.',
    'Register with your Mobile Number, Email ID, and User Name on our platform.',
    'Login using your Mobile Number and Password.',
    'Select the Game type, choose your favourite number, and start playing.',
    'Get a chance to win up to 10 Lac Points.'
  ),
  'youtube_url', 'https://www.youtube.com'
)),
('satta_api', JSON_OBJECT(
  'endpoint', 'https://sattaapi.com/wp-json/satta/v1/results',
  'api_key', 'HBLOL5BYBNOKTSIRFEN3',
  'domain_key', 'AAPF94QZ0CT9OZADHDFG6C7KQ',
  'domain', 'sara777.work',
  'auto_sync', true,
  'expiry', '',
  'last_sync_at', NULL,
  'last_sync_status', 'never',
  'last_sync_message', 'Not synced yet',
  'last_synced_count', 0,
  'last_results_updated', 0,
  'last_bids_settled', 0
))
ON DUPLICATE KEY UPDATE `value_json` = VALUES(`value_json`);

INSERT INTO `notifications` (`user_id`, `title`, `body`) VALUES
(NULL, 'Welcome to Sara777', 'Your account is ready. Explore what is new.'),
(NULL, 'New games added', 'Fresh games are now available in the lobby.');
