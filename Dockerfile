FROM php:8.5-apache
LABEL org.opencontainers.image.authors="Christoph Kappestein <christoph.kappestein@gmail.com>"
LABEL org.opencontainers.image.url="https://www.fusio-project.org"
LABEL org.opencontainers.image.documentation="https://docs.fusio-project.org"
LABEL org.opencontainers.image.source="https://github.com/apioo/fusio"
LABEL org.opencontainers.image.version="7.3.0"
LABEL org.opencontainers.image.licenses="Apache-2.0"
LABEL org.opencontainers.image.title="Fusio"
LABEL org.opencontainers.image.description="Self-Hosted API Management for Builders"

ENV FUSIO_PROJECT_KEY="42eec18ffdbffc9fda6110dcc705d6ce"
ENV FUSIO_ENV="prod"
ENV FUSIO_DEBUG="false"
ENV FUSIO_CONNECTION="pdo-mysql://fusio:61ad6c605975@localhost/fusio"

ENV FUSIO_BACKEND_USER="demo"
ENV FUSIO_BACKEND_EMAIL="demo@fusio-project.org"
ENV FUSIO_BACKEND_PW="75dafcb12c4f"

ENV FUSIO_MAILER="native://default"
ENV FUSIO_MESSENGER="doctrine://default"
ENV FUSIO_URL=""
ENV FUSIO_APPS_URL=""
ENV FUSIO_MAIL_SENDER=""
ENV FUSIO_TRUSTED_IP_HEADER=""
ENV FUSIO_TENANT_ID=""
ENV FUSIO_MARKETPLACE="off"

ENV FUSIO_WORKER_JAVA=""
ENV FUSIO_WORKER_JAVASCRIPT=""
ENV FUSIO_WORKER_PHP=""
ENV FUSIO_WORKER_PYTHON=""

ARG FUSIO_VERSION="7.3.0"
ARG FUSIO_APP_BACKEND="7.3.0"
ARG FUSIO_APP_DEVELOPER="7.3.0"
ARG FUSIO_APP_ACCOUNT="2.4.0"
ARG FUSIO_APP_AGENT="0.1.2"
ARG FUSIO_APP_FORM="0.1.1"
ARG FUSIO_APP_REDOC="1.0.4"

ARG COMPOSER_VERSION="2.10.2"
ARG COMPOSER_SHA256="5ee7125f8a30a34d246cefdc0bc85b8a783b28f2aec968994118512350d28027"

# install default packages
RUN apt-get update && apt-get -y install --no-install-recommends \
    wget \
    git \
    unzip \
    cron \
    sudo \
    supervisor \
    default-mysql-client \
    libpq-dev \
    libxml2-dev \
    libcurl3-dev \
    libzip-dev \
    libonig-dev \
    libpng-dev \
    libmemcached-dev \
    openssl \
    libssl-dev \
    libicu-dev \
    libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

# install php extensions
# note: curl, dom, mbstring, opcache, pdo, simplexml and xml are already built into the php base image
RUN docker-php-ext-install \
    pgsql \
    mysqli \
    pdo_mysql \
    pdo_pgsql \
    bcmath \
    zip \
    intl \
    gd \
    soap \
    sockets

# install pecl
RUN pecl install memcached-3.4.0 \
    && pecl install mongodb-2.5.10

RUN docker-php-ext-enable \
    memcached \
    mongodb

# install composer
RUN wget -O /usr/bin/composer https://getcomposer.org/download/${COMPOSER_VERSION}/composer.phar
RUN echo "${COMPOSER_SHA256} */usr/bin/composer" | sha256sum -c -
RUN chmod +x /usr/bin/composer

# install fusio
RUN mkdir /var/www/html/fusio
RUN wget -O /var/www/html/fusio/fusio.zip "https://github.com/apioo/fusio/releases/download/v${FUSIO_VERSION}/fusio.zip"
RUN cd /var/www/html/fusio && unzip fusio.zip
RUN rm /var/www/html/fusio/fusio.zip
COPY ./fusio /var/www/html/fusio
RUN cd /var/www/html/fusio && /usr/bin/composer install --no-dev --classmap-authoritative
RUN chmod +x /var/www/html/fusio/bin/fusio

# apache config
RUN rm /etc/apache2/sites-available/*.conf
RUN rm /etc/apache2/sites-enabled/*.conf
COPY ./apache/fusio.conf /etc/apache2/sites-available/fusio.conf
RUN a2enmod rewrite
RUN a2ensite fusio

# supervisor config
COPY supervisor/fusio.conf /etc/supervisor/conf.d/fusio.conf

# php config
RUN mv "${PHP_INI_DIR}/php.ini-production" "${PHP_INI_DIR}/php.ini"
COPY ./php/fusio.ini "${PHP_INI_DIR}/conf.d/fusio.ini"

RUN cd /var/www/html/fusio

# install apps
RUN mkdir /var/www/html/fusio/public/apps/fusio
RUN wget -O /var/www/html/fusio/public/apps/fusio/fusio.zip "https://github.com/apioo/fusio-apps-backend/releases/download/v${FUSIO_APP_BACKEND}/fusio.zip"
RUN cd /var/www/html/fusio/public/apps/fusio && unzip fusio.zip
RUN rm /var/www/html/fusio/public/apps/fusio/fusio.zip

RUN mkdir /var/www/html/fusio/public/apps/developer
RUN wget -O /var/www/html/fusio/public/apps/developer/developer.zip "https://github.com/apioo/fusio-apps-developer/releases/download/v${FUSIO_APP_DEVELOPER}/developer.zip"
RUN cd /var/www/html/fusio/public/apps/developer && unzip developer.zip
RUN rm /var/www/html/fusio/public/apps/developer/developer.zip

RUN mkdir /var/www/html/fusio/public/apps/account
RUN wget -O /var/www/html/fusio/public/apps/account/account.zip "https://github.com/apioo/fusio-apps-account/releases/download/v${FUSIO_APP_ACCOUNT}/account.zip"
RUN cd /var/www/html/fusio/public/apps/account && unzip account.zip
RUN rm /var/www/html/fusio/public/apps/account/account.zip

RUN wget -O /var/www/html/fusio/public/apps/redoc.zip "https://github.com/apioo/fusio-apps-redoc/archive/refs/tags/v${FUSIO_APP_REDOC}.zip"
RUN cd /var/www/html/fusio/public/apps && unzip redoc.zip
RUN rm /var/www/html/fusio/public/apps/redoc.zip
RUN cd /var/www/html/fusio/public/apps && mv fusio-apps-redoc-${FUSIO_APP_REDOC} redoc

RUN wget -O /var/www/html/fusio/public/apps/agent.zip "https://github.com/apioo/fusio-apps-agent/archive/refs/tags/v${FUSIO_APP_AGENT}.zip"
RUN cd /var/www/html/fusio/public/apps && unzip agent.zip
RUN rm /var/www/html/fusio/public/apps/agent.zip
RUN cd /var/www/html/fusio/public/apps && mv fusio-apps-agent-${FUSIO_APP_AGENT} agent

RUN wget -O /var/www/html/fusio/public/apps/form.zip "https://github.com/apioo/fusio-apps-form/archive/refs/tags/v${FUSIO_APP_FORM}.zip"
RUN cd /var/www/html/fusio/public/apps && unzip form.zip
RUN rm /var/www/html/fusio/public/apps/form.zip
RUN cd /var/www/html/fusio/public/apps && mv fusio-apps-form-${FUSIO_APP_FORM} form

# clean up files
RUN rm /var/www/html/fusio/public/install.php
RUN rm -r /tmp/pear

# chown
RUN chown -R www-data: /var/www/html/fusio

# create cron
RUN echo "" > /etc/cron.d/fusio
RUN echo "* * * * * www-data /var/www/html/fusio/run_cron.sh cronjob" >> /etc/cron.d/fusio
RUN echo "0 0 1 * * www-data /var/www/html/fusio/run_cron.sh log_rotate" >> /etc/cron.d/fusio
RUN echo "0 0 1 * * www-data /var/www/html/fusio/run_cron.sh clean" >> /etc/cron.d/fusio
RUN chmod 0644 /etc/cron.d/fusio
RUN chmod +x /var/www/html/fusio/run_cron.sh

# add entrypoint
COPY ./docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

EXPOSE 80

ENTRYPOINT ["/docker-entrypoint.sh"]
