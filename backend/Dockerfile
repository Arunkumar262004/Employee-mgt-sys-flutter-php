# -----------------------------------------------------------------------------
# Production image for the Laravel API (used by Render; works on any Docker host).
#
#   docker build -t zylu-employee-api ./backend
#   docker run -p 8080:10000 -e APP_KEY=base64:... -e DB_URL=postgresql://... zylu-employee-api
#
# Stage 1 installs Composer dependencies; stage 2 is Apache + PHP serving public/.
# -----------------------------------------------------------------------------

# ---- Stage 1: PHP dependencies (no dev packages such as PHPUnit / Faker) ------
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
# --no-scripts: artisan isn't copied yet; package discovery runs in stage 2.
RUN composer install --no-dev --no-interaction --prefer-dist --no-scripts --no-progress

# ---- Stage 2: runtime -----------------------------------------------------------
FROM php:8.3-apache

# PostgreSQL (Neon) and MySQL drivers. SQLite and mbstring are built into the image.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq-dev \
    && docker-php-ext-install pdo_pgsql pdo_mysql opcache \
    && rm -rf /var/lib/apt/lists/*

# Apache: serve Laravel's public/ folder and allow its .htaccess rewrites.
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri 's!AllowOverride None!AllowOverride All!g' /etc/apache2/apache2.conf \
    && a2enmod rewrite headers \
    && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

WORKDIR /var/www/html
COPY . .
COPY --from=vendor /app/vendor ./vendor

# Optimised autoloader + package discovery (needs artisan, hence after COPY).
COPY --from=vendor /usr/bin/composer /usr/bin/composer
RUN composer dump-autoload --no-dev --optimize --no-interaction \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod +x docker/entrypoint.sh

# Render routes traffic to $PORT (10000 by default); the entrypoint makes Apache listen there.
ENV PORT=10000
EXPOSE 10000

ENTRYPOINT ["docker/entrypoint.sh"]
CMD ["apache2-foreground"]
