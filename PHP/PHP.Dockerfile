FROM php:8.3-fpm

RUN apt-get update && apt-get install -y --no-install-recommends \
        zlib1g-dev libpng-dev libjpeg-dev libfreetype6-dev \
        curl libicu-dev libxml2-dev libxslt-dev libzip-dev zip \
        libsodium-dev libyaml-dev ca-certificates \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
        mysqli pdo pdo_mysql gettext zip gd intl soap opcache xsl sodium exif \
    && docker-php-ext-enable \
        mysqli pdo pdo_mysql gettext zip gd intl soap opcache xsl sodium exif \
    && pecl install yaml \
    && echo "extension=yaml.so" > /usr/local/etc/php/conf.d/ext-yaml.ini \
    && docker-php-ext-enable yaml \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /var/www/html /var/www/moodledata \
    && chown -R www-data:www-data /var/www/html /var/www/moodledata

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["entrypoint.sh"]
CMD ["php-fpm"]