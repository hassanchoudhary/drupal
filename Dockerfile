# Drupal 11 production image for Railway
FROM php:8.3-apache

# --- System libraries + PHP extensions Drupal needs ---
RUN apt-get update && apt-get install -y --no-install-recommends \
      git unzip default-mysql-client \
      libpng-dev libjpeg62-turbo-dev libfreetype6-dev libzip-dev libonig-dev \
  && docker-php-ext-configure gd --with-freetype --with-jpeg \
  && docker-php-ext-install -j"$(nproc)" gd pdo_mysql opcache zip \
  && rm -rf /var/lib/apt/lists/*

# --- Apache: docroot -> web/, enable clean URLs ---
ENV APACHE_DOCUMENT_ROOT=/var/www/html/web
RUN a2enmod rewrite \
  && sed -ri 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
  && sed -ri 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

# --- Sensible PHP runtime settings ---
RUN { \
      echo 'memory_limit=256M'; \
      echo 'upload_max_filesize=64M'; \
      echo 'post_max_size=64M'; \
      echo 'max_execution_time=120'; \
    } > /usr/local/etc/php/conf.d/drupal.ini

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# --- App + PHP dependencies ---
COPY . .
RUN composer install --no-dev --optimize-autoloader --no-interaction

# --- Env-driven settings (no secrets), writable files + config dirs ---
RUN cp docker/settings.docker.php web/sites/default/settings.php \
  && mkdir -p web/sites/default/files config/sync \
  && chown -R www-data:www-data web/sites/default/files \
  && chmod -R 775 web/sites/default/files

ENV PATH="/var/www/html/vendor/bin:${PATH}"

COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["entrypoint.sh"]
CMD ["apache2-foreground"]
