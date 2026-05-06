ARG COMPOSER_VERSION="2.8.5"

FROM composer:${COMPOSER_VERSION} AS composer

FROM php:8.5.5-fpm

LABEL maintainer="dl@varme.pw"

ENV TZ=Europe/Moscow \
    LOCALTIME=Europe/Moscow \
    PHP_MEMORY_LIMIT=256M \
    XDEBUG=off \
    XDEBUG_PORT=9003

ARG UID=1000
ARG GID=1000

RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

RUN set -ex && apt-get update && apt-get install -y ssmtp wget git nano libmemcached-dev zlib1g-dev libssl-dev

COPY --from=mlocati/php-extension-installer /usr/bin/install-php-extensions /usr/local/bin/

RUN  IPE_GD_WITHOUTAVIF=1 IPE_ICU_EN_ONLY=1 IPE_KEEP_SYSPKG_CACHE=1 install-php-extensions \
     bcmath \
     exif \
     gd \
     gmp \
     imagick \
     intl \
     ldap \
     mysqli \
     pcntl \
     pdo_mysql \
     pdo_pgsql \
     pgsql \
     soap \
     sockets \
     xdebug \
     zip

RUN  IPE_ICU_EN_ONLY=1 IPE_DONT_ENABLE=1 install-php-extensions \
     websupport-sk/pecl-memcache@ac8e8c521a18aae14c8f2859694536ead304ce97 \
     memcached \
     redis \
     xhprof

COPY --from=composer /usr/bin/composer /usr/local/bin/composer

RUN groupmod --gid ${GID} www-data && \
    usermod --non-unique --uid ${UID} --gid ${GID} www-data

RUN mkdir /var/www/.composer && \
    mkdir /var/www/.ssh

RUN chown www-data:www-data /var/www -R && \
    chown www-data:www-data /usr/local/etc/php/conf.d -R && \
    chown www-data:www-data /var/www/.composer && \
    chown www-data:www-data /var/www/.ssh

COPY php.ini /usr/local/etc/php
COPY ssmtp.conf /etc/ssmtp/
COPY .bashrc /var/www/
COPY docker-entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

WORKDIR /var/www
USER www-data:www-data

ENTRYPOINT ["/entrypoint.sh"]
CMD ["php-fpm"]
