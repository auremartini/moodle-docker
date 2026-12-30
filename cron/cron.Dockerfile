FROM php:8.3-fpm

RUN apt-get update && apt-get install -y --no-install-recommends \
        zlib1g-dev libpng-dev libjpeg-dev libfreetype6-dev \
        curl libicu-dev libxml2-dev libxslt-dev libzip-dev zip \
        libsodium-dev tzdata cron logrotate ca-certificates procps \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
        mysqli pdo pdo_mysql gettext zip gd intl soap opcache xsl sodium exif \
    && ln -snf /usr/share/zoneinfo/Europe/Zurich /etc/localtime \
    && echo "Europe/Zurich" > /etc/timezone \
    && apt-get purge -y --auto-remove tzdata \
    && rm -rf /var/lib/apt/lists/*

COPY crontab /etc/cron.d/moodle-cron
COPY moodle-cron-run.sh /usr/local/bin/moodle-cron-run.sh
COPY moodle-cron.logrotate /etc/logrotate.d/moodle-cron

RUN sed -i 's/\r$//' /etc/cron.d/moodle-cron /usr/local/bin/moodle-cron-run.sh /etc/logrotate.d/moodle-cron \
    && chmod 0644 /etc/cron.d/moodle-cron /etc/logrotate.d/moodle-cron \
    && chmod 0755 /usr/local/bin/moodle-cron-run.sh \
    && mkdir -p /var/log/cron /var/lib/logrotate \
    && touch /var/log/cron/cron.log \
    && chown -R www-data:www-data /var/log/cron

COPY entrypoint-cron.sh /usr/local/bin/entrypoint-cron.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint-cron.sh \
    && chmod 0755 /usr/local/bin/entrypoint-cron.sh
CMD ["/usr/local/bin/entrypoint-cron.sh"]