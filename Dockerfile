FROM php:8.2-apache

# Install system dependencies and GD extension for image uploads
RUN apt-get update && apt-get install -y --no-install-recommends \
    libpng-dev \
    libjpeg62-turbo-dev \
    libfreetype6-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" gd \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Enable Apache rewrite & headers modules and allow .htaccess overrides
RUN a2enmod rewrite headers \
    && printf "ServerName localhost\n" > /etc/apache2/conf-available/servername.conf \
    && a2enconf servername \
    && sed -i '/<Directory \/var\/www\/>/,/<\/Directory>/ s/AllowOverride None/AllowOverride All/' /etc/apache2/apache2.conf \
    && printf '%s\n' \
        '<VirtualHost *:80>' \
        '    ServerAdmin webmaster@localhost' \
        '    DocumentRoot /var/www/html' \
        '' \
        '    <IfModule mod_rewrite.c>' \
        '        RewriteEngine On' \
        '        # Redirect directory requests without trailing slash using forwarded proto & Host' \
        '        # so Apache behind a reverse proxy never leaks internal $PORT (e.g. :10000)' \
        '        RewriteCond %{HTTP_HOST} !^$' \
        '        RewriteCond %{DOCUMENT_ROOT}%{REQUEST_URI} -d' \
        '        RewriteCond %{REQUEST_URI} !/$' \
        '        RewriteCond %{HTTP:X-Forwarded-Proto} ^https$ [NC]' \
        '        RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI}/ [R=301,L]' \
        '' \
        '        RewriteCond %{HTTP_HOST} !^$' \
        '        RewriteCond %{DOCUMENT_ROOT}%{REQUEST_URI} -d' \
        '        RewriteCond %{REQUEST_URI} !/$' \
        '        RewriteCond %{HTTP:X-Forwarded-Proto} !^https$ [NC]' \
        '        RewriteRule ^ http://%{HTTP_HOST}%{REQUEST_URI}/ [R=301,L]' \
        '    </IfModule>' \
        '' \
        '    ErrorLog ${APACHE_LOG_DIR}/error.log' \
        '    CustomLog ${APACHE_LOG_DIR}/access.log combined' \
        '</VirtualHost>' \
        > /etc/apache2/sites-available/000-default.conf

# Production PHP settings so deprecation/notice warnings never break JSON AJAX responses
RUN { \
    echo "display_errors = Off"; \
    echo "log_errors = On"; \
    echo "error_reporting = E_ALL & ~E_DEPRECATED & ~E_NOTICE"; \
    echo "upload_max_filesize = 20M"; \
    echo "post_max_size = 25M"; \
    echo "memory_limit = 256M"; \
    } > /usr/local/etc/php/conf.d/aqpg-prod.ini

WORKDIR /var/www/html

# Copy application files into Apache document root
COPY aqpg/ /var/www/html/

# Copy entrypoint script (handles Render's dynamic $PORT)
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/docker-entrypoint.sh \
    && chmod +x /usr/local/bin/docker-entrypoint.sh

# Ensure upload and editable HTML paths are writable by Apache
RUN mkdir -p /var/www/html/uploads/avatars /var/www/html/uploads/rusers /var/www/html/uploads/banner \
    && chown -R www-data:www-data /var/www/html/uploads \
    && chmod -R 775 /var/www/html/uploads \
    && chown www-data:www-data /var/www/html/about.html /var/www/html/home.html /var/www/html/welcome.html

EXPOSE 10000

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
