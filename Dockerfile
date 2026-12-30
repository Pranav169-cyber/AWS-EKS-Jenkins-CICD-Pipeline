FROM ubuntu:24.04
RUN apt-get update -y && apt-get upgrade -y && apt-get install -y apache2 \
    && rm -f /usr/bin/pebble /etc/ssl/private/ssl-cert-snakeoil.key
COPY . /var/www/html
CMD ["/usr/sbin/apache2ctl", "-D", "FOREGROUND"]
