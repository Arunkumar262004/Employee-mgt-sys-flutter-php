#!/bin/sh
# Container start-up for the Laravel API.
#
# 1. Make Apache listen on $PORT (Render sets it; defaults to 10000).
# 2. Fail fast with a clear message if required settings are missing.
# 3. Cache config/routes, run migrations, seed demo data (only into an empty table).
# 4. Hand over to Apache (the CMD).
set -e

PORT="${PORT:-10000}"
sed -ri "s/^Listen .*/Listen ${PORT}/" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:[0-9]+>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf

if [ -z "$APP_KEY" ]; then
  echo "ERROR: APP_KEY is not set. Generate one locally with: php artisan key:generate --show" >&2
  exit 1
fi

# Config is read from environment variables (there is no .env file in the image).
php artisan config:cache
php artisan route:cache

# Safe on every deploy: migrate only applies new migrations; the seeder skips
# a table that already has employees.
php artisan migrate --force
php artisan db:seed --force

exec "$@"
