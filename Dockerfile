FROM php:8.4-cli AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
    nginx \
    ca-certificates \
    curl \
    git \
    unzip \
    libpng-dev \
    libzip-dev \
    libpq-dev \
    libicu-dev \
    && docker-php-ext-install -j"$(nproc)" bcmath intl opcache pdo_pgsql pgsql zip \
    && apt-get purge -y git unzip \
    && apt-get autoremove -y \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

COPY composer.json composer.lock package.json package-lock.json ./
RUN composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader --no-scripts \
    && npm ci

COPY . .

RUN npm run build \
    && composer run-script post-autoload-dump \
    && mkdir -p storage/framework/{cache,sessions,views} storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache \
    && php artisan optimize

COPY docker/nginx.conf /etc/nginx/sites-available/default
COPY docker/php.ini /usr/local/etc/php/conf.d/99-production.ini
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh \
    && mkdir -p /run/php

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
