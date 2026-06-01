#!/usr/bin/env bash
set -e
cd /var/www/html

# --- Make Apache listen on Railway's assigned $PORT ---
PORT="${PORT:-8080}"
sed -ri "s/^Listen .*/Listen ${PORT}/" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:[0-9]+>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf

# --- Wait for the database to accept connections ---
echo "Waiting for database..."
tries=0
until php -r '
  $h=getenv("DB_HOST")?:getenv("MYSQLHOST");
  $p=getenv("DB_PORT")?:(getenv("MYSQLPORT")?:3306);
  $u=getenv("DB_USER")?:getenv("MYSQLUSER");
  $w=getenv("DB_PASS")?:getenv("MYSQLPASSWORD");
  $d=getenv("DB_NAME")?:getenv("MYSQLDATABASE");
  try { new PDO("mysql:host=$h;port=$p;dbname=$d",$u,$w); exit(0);} catch(Exception $e){ exit(1);} ' 2>/dev/null; do
  tries=$((tries+1))
  if [ "$tries" -gt 30 ]; then echo "WARNING: database not reachable after 60s, continuing..."; break; fi
  sleep 2
done

# --- Install Drupal on first boot, otherwise apply pending updates ---
if ! drush status --field=bootstrap 2>/dev/null | grep -qi successful; then
  echo "No Drupal install detected — running site:install..."
  drush site:install standard -y \
    --account-name="${DRUPAL_ADMIN_USER:-admin}" \
    --account-pass="${DRUPAL_ADMIN_PASS:-admin}" \
    --site-name="${DRUPAL_SITE_NAME:-Drupal on Railway}" \
    --existing-config=0 || echo "site:install reported an issue (continuing)"
else
  echo "Drupal already installed — applying database updates..."
  drush updatedb -y || true
  drush cache:rebuild || true
fi

chown -R www-data:www-data web/sites/default/files 2>/dev/null || true

exec "$@"
