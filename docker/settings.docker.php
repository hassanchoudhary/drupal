<?php

/**
 * Drupal settings for containerized / Railway deployment.
 *
 * Contains NO secrets — all sensitive values come from environment variables
 * injected by the platform (Railway MySQL service + project variables).
 */

// Database — supports both DB_* and Railway's native MYSQL* variables.
$databases['default']['default'] = [
  'driver'    => 'mysql',
  'host'      => getenv('DB_HOST') ?: getenv('MYSQLHOST'),
  'port'      => getenv('DB_PORT') ?: (getenv('MYSQLPORT') ?: '3306'),
  'database'  => getenv('DB_NAME') ?: getenv('MYSQLDATABASE'),
  'username'  => getenv('DB_USER') ?: getenv('MYSQLUSER'),
  'password'  => getenv('DB_PASS') ?: getenv('MYSQLPASSWORD'),
  'prefix'    => '',
  'collation' => 'utf8mb4_general_ci',
];

// Required: set HASH_SALT as a Railway variable to a long random string.
$settings['hash_salt'] = getenv('HASH_SALT') ?: 'set-HASH_SALT-env-var';

// Trusted hosts: all Railway domains, plus an optional custom domain.
$settings['trusted_host_patterns'] = ['^.+\.railway\.app$'];
if ($custom = getenv('TRUSTED_HOST')) {
  $settings['trusted_host_patterns'][] = $custom;
}

$settings['config_sync_directory'] = '../config/sync';
$settings['update_free_access'] = FALSE;
$settings['file_temp_path'] = '/tmp';

// Railway terminates TLS in front of the container.
$settings['reverse_proxy'] = TRUE;
if (!empty($_SERVER['REMOTE_ADDR'])) {
  $settings['reverse_proxy_addresses'] = [$_SERVER['REMOTE_ADDR']];
}

// Allow a local override if ever present.
if (file_exists($app_root . '/' . $site_path . '/settings.local.php')) {
  include $app_root . '/' . $site_path . '/settings.local.php';
}
