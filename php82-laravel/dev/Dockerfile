FROM publiocavalcante/php:8.2

ENV PORT=80
ARG UID=1000
ARG GID=1000

USER root:root
RUN php -r 'if (version_compare(PHP_VERSION, "8.2.35", "<")) { fwrite(STDERR, "PHP 8.2.35 or newer is required to include the October 21, 2026 security fixes."); exit(1); }'

# Installing XDebug
RUN apk add php82-xdebug \
    && apk cache clean \
    && echo \
        $'\n'[xdebug] \
        $'\n'zend_extension=xdebug \
        $'\n'xdebug.mode=debug \
        $'\n'xdebug.discover_client_host=0 \
        $'\n'xdebug.client_host=host.docker.internal \
        $'\n'xdebug.start_with_request=yes \
        >> /etc/php82/php.ini

# Switch to user
USER "${UID}":"${GID}"

CMD ["sh", "-c", "php artisan serve --host=localhost --port ${PORT}"]
