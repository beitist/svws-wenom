FROM php:8.3.37-apache-bookworm@sha256:353569a793b80b5e7e90bd750f5939e21b9f2a96b22cf77d6fa86cb0fc23570f

RUN php -r 'exit(extension_loaded("pdo_sqlite") ? 0 : 1);' \
    && a2enmod rewrite headers

COPY docker/apache.conf /etc/apache2/sites-available/000-default.conf
COPY docker/php.ini /usr/local/etc/php/conf.d/wenom.ini
COPY WeNoM-1.5.2/ /var/www/wenom/
RUN mkdir -p /var/www/wenom/db && chown www-data:www-data /var/www/wenom/db

