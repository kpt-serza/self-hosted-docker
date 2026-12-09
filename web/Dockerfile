FROM php:8.3-apache
RUN apt-get update && apt-get install -y --no-install-recommends curl \
    && docker-php-ext-install -j"$(nproc)" mysqli pdo_mysql \
    && rm -rf /var/lib/apt/lists/*
COPY healthz.php /usr/local/lib/healthz.php
COPY healthz.conf /etc/apache2/conf-enabled/healthz.conf
COPY app/ /var/www/html/
RUN chown -R root:root /var/www/html && chmod -R a+rX /var/www/html
