FROM publiocavalcante/php:8.2

ARG UID=1000
ARG GID=1000

USER root:root
RUN php -r 'if (version_compare(PHP_VERSION, "8.2.35", "<")) { fwrite(STDERR, "PHP 8.2.35 or newer is required to include the October 21, 2026 security fixes."); exit(1); }'

COPY start /usr/local/bin/start
RUN chmod a+X /usr/local/bin/start

# Switch to user
USER "${UID}":"${GID}"

CMD ["/usr/local/bin/start"]
#CMD ["sh"]
