FROM node:22-alpine AS node
FROM composer:2 AS composer

# 1. Stage خاص بالـ PHP dependencies و Frontend build
FROM php:8.4-cli-alpine AS builder

COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -sf /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -sf /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

COPY --from=composer /usr/bin/composer /usr/bin/composer

RUN apk add --no-cache libstdc++ libzip oniguruma \
    && apk add --no-cache --virtual .build-deps $PHPIZE_DEPS libzip-dev oniguruma-dev \
    && docker-php-ext-install mbstring zip bcmath \
    && apk del .build-deps

WORKDIR /app

COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader --no-scripts

COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN composer dump-autoload --optimize \
    && npm run build

# 2. Stage النهائي للـ Production (Nginx + PHP-FPM + Supervisor)
FROM php:8.4-fpm-alpine AS production

COPY --from=composer /usr/bin/composer /usr/bin/composer

# pdo_pgsql is required: the production database is Supabase (PostgreSQL).
RUN apk add --no-cache nginx supervisor zip unzip curl libzip oniguruma libpq \
    && apk add --no-cache --virtual .build-deps $PHPIZE_DEPS libzip-dev oniguruma-dev postgresql-dev \
    && docker-php-ext-install pdo_pgsql mbstring zip bcmath opcache \
    && apk del .build-deps

WORKDIR /var/www/html

COPY --chown=www-data:www-data . .
COPY --from=builder --chown=www-data:www-data /app/vendor ./vendor
COPY --from=builder --chown=www-data:www-data /app/public/build ./public/build

COPY docker/nginx.conf /etc/nginx/http.d/default.conf
COPY docker/supervisord.conf /etc/supervisord.conf

RUN mkdir -p /run/nginx /var/log/supervisor storage/framework/{sessions,views,cache} storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

EXPOSE 8000

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisord.conf"]