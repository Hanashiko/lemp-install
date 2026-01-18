#!/bin/bash

#===============================================
# LEMP Stack Auto-Installer for Ubuntu
# Version: 1.1 (Fixed)
#===============================================

# Кольори для виводу
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Логування
LOG_FILE="/var/log/lemp-install.log"
exec 1> >(tee -a "$LOG_FILE") 2>&1

log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Перевірка root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "Цей скрипт потрібно запускати з правами root (sudo)"
    fi
}

# Перевірка дистрибутива
check_distro() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        DISTRO=$ID
        VERSION=$VERSION_ID
        
        if [[ "$DISTRO" != "ubuntu" ]]; then
            error "Поки що підтримується тільки Ubuntu. Виявлено: $DISTRO"
        fi
        
        log "Виявлено: $PRETTY_NAME"
    else
        error "Не вдалося визначити дистрибутив"
    fi
}

# Конфігурація за замовчуванням
PHP_VERSION="8.3"
MYSQL_ROOT_PASS=""
DB_TYPE="mysql"
INSTALL_PHPMYADMIN=false
INSTALL_CERTBOT=false
CREATE_SAMPLE_VHOST=false
SAMPLE_DOMAIN=""

# Інтерактивне меню
show_menu() {
    clear
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════╗"
    echo "║         LEMP Stack Installer for Ubuntu               ║"
    echo "╠═══════════════════════════════════════════════════════╣"
    echo "║  L - Linux (Ubuntu)                                   ║"
    echo "║  E - Nginx (Engine-X)                                 ║"
    echo "║  M - MySQL/MariaDB                                    ║"
    echo "║  P - PHP                                              ║"
    echo "╚═══════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo ""
    echo "Оберіть опції встановлення:"
    echo ""
    
    # PHP версія
    echo -e "${YELLOW}1. Версія PHP:${NC}"
    echo "   1) PHP 8.1"
    echo "   2) PHP 8.2"
    echo "   3) PHP 8.3 (рекомендовано)"
    read -p "   Ваш вибір [3]: " php_choice
    case $php_choice in
        1) PHP_VERSION="8.1" ;;
        2) PHP_VERSION="8.2" ;;
        *) PHP_VERSION="8.3" ;;
    esac
    
    # База даних
    echo ""
    echo -e "${YELLOW}2. База даних:${NC}"
    echo "   1) MySQL 8.0"
    echo "   2) MariaDB 10.11"
    read -p "   Ваш вибір [1]: " db_choice
    case $db_choice in
        2) DB_TYPE="mariadb" ;;
        *) DB_TYPE="mysql" ;;
    esac
    
    # Пароль MySQL root
    echo ""
    echo -e "${YELLOW}3. Пароль для root користувача БД:${NC}"
    read -sp "   Введіть пароль (Enter для автогенерації): " MYSQL_ROOT_PASS
    echo ""
    if [[ -z "$MYSQL_ROOT_PASS" ]]; then
        MYSQL_ROOT_PASS=$(openssl rand -base64 16 | tr -d '/+=' | head -c 16)
        info "Згенеровано пароль: $MYSQL_ROOT_PASS"
    fi
    
    # phpMyAdmin
    echo ""
    read -p "4. Встановити phpMyAdmin? [y/N]: " pma_choice
    [[ "$pma_choice" =~ ^[Yy]$ ]] && INSTALL_PHPMYADMIN=true
    
    # Certbot
    echo ""
    read -p "5. Встановити Certbot (Let's Encrypt SSL)? [y/N]: " certbot_choice
    [[ "$certbot_choice" =~ ^[Yy]$ ]] && INSTALL_CERTBOT=true
    
    # Sample vhost
    echo ""
    read -p "6. Створити приклад віртуального хоста? [y/N]: " vhost_choice
    if [[ "$vhost_choice" =~ ^[Yy]$ ]]; then
        CREATE_SAMPLE_VHOST=true
        read -p "   Введіть домен (наприклад, example.com): " SAMPLE_DOMAIN
    fi
    
    # Підтвердження
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
    echo "Буде встановлено:"
    echo "  • Nginx (остання стабільна версія)"
    echo "  • PHP $PHP_VERSION з основними модулями"
    echo "  • $DB_TYPE"
    [[ "$INSTALL_PHPMYADMIN" == true ]] && echo "  • phpMyAdmin"
    [[ "$INSTALL_CERTBOT" == true ]] && echo "  • Certbot"
    [[ "$CREATE_SAMPLE_VHOST" == true ]] && echo "  • Віртуальний хост: $SAMPLE_DOMAIN"
    echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
    echo ""
    
    read -p "Продовжити встановлення? [Y/n]: " confirm
    if [[ "$confirm" =~ ^[Nn]$ ]]; then
        echo "Встановлення скасовано."
        exit 0
    fi
}

# Оновлення системи
update_system() {
    log "Оновлення системи..."
    apt-get update || error "Не вдалося оновити список пакетів"
    apt-get upgrade -y || warn "Деякі пакети не вдалося оновити"
    apt-get install -y software-properties-common curl wget gnupg2 ca-certificates lsb-release apt-transport-https || error "Не вдалося встановити базові пакети"
    log "Систему оновлено"
}

# Встановлення Nginx
install_nginx() {
    log "Встановлення Nginx..."
    
    # Видаляємо стару версію якщо є
    apt-get remove -y nginx nginx-common nginx-core 2>/dev/null || true
    
    # Додаємо офіційний репозиторій Nginx
    curl -fsSL https://nginx.org/keys/nginx_signing.key | gpg --dearmor -o /usr/share/keyrings/nginx-archive-keyring.gpg || error "Не вдалося додати ключ Nginx"
    
    echo "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] http://nginx.org/packages/ubuntu $(lsb_release -cs) nginx" > /etc/apt/sources.list.d/nginx.list
    
    apt-get update || error "Не вдалося оновити репозиторії"
    apt-get install -y nginx || error "Не вдалося встановити Nginx"
    
    # Створюємо директорії
    mkdir -p /etc/nginx/sites-available /etc/nginx/sites-enabled /var/www/html
    
    # Базова конфігурація
    cat > /etc/nginx/nginx.conf << 'NGINXCONF'
user www-data;
worker_processes auto;
pid /run/nginx.pid;
error_log /var/log/nginx/error.log;

events {
    worker_connections 1024;
    multi_accept on;
}

http {
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 2048;
    server_tokens off;
    
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    
    access_log /var/log/nginx/access.log;
    error_log /var/log/nginx/error.log;
    
    gzip on;
    gzip_vary on;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types text/plain text/css text/xml application/json application/javascript application/rss+xml application/atom+xml image/svg+xml;
    
    include /etc/nginx/conf.d/*.conf;
    include /etc/nginx/sites-enabled/*;
}
NGINXCONF

    # Видаляємо дефолтний конфіг
    rm -f /etc/nginx/conf.d/default.conf
    
    # Дефолтний сайт
    cat > /etc/nginx/sites-available/default << 'DEFAULTSITE'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    
    root /var/www/html;
    index index.php index.html index.htm;
    
    server_name _;
    
    location / {
        try_files $uri $uri/ =404;
    }
    
    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_pass unix:/var/run/php/php-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_index index.php;
    }
    
    location ~ /\.ht {
        deny all;
    }
}
DEFAULTSITE

    ln -sf /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default
    
    # Створюємо www-data користувача якщо немає
    id -u www-data &>/dev/null || useradd -r -s /sbin/nologin www-data
    
    # Тестова сторінка
    echo "<h1>Nginx працює!</h1><p><?php phpinfo(); ?></p>" > /var/www/html/index.html
    
    systemctl enable nginx
    systemctl start nginx || systemctl restart nginx
    
    log "Nginx встановлено успішно"
}

# Встановлення PHP
install_php() {
    log "Встановлення PHP $PHP_VERSION..."
    
    # Додаємо репозиторій
    add-apt-repository -y ppa:ondrej/php || error "Не вдалося додати PHP репозиторій"
    apt-get update || error "Не вдалося оновити репозиторії"
    
    # Встановлюємо PHP
    apt-get install -y \
        php${PHP_VERSION}-fpm \
        php${PHP_VERSION}-cli \
        php${PHP_VERSION}-common \
        php${PHP_VERSION}-mysql \
        php${PHP_VERSION}-curl \
        php${PHP_VERSION}-gd \
        php${PHP_VERSION}-mbstring \
        php${PHP_VERSION}-xml \
        php${PHP_VERSION}-zip \
        php${PHP_VERSION}-bcmath \
        php${PHP_VERSION}-intl \
        php${PHP_VERSION}-opcache || error "Не вдалося встановити PHP"
    
    # Налаштування
    PHP_INI="/etc/php/${PHP_VERSION}/fpm/php.ini"
    if [[ -f "$PHP_INI" ]]; then
        sed -i "s/memory_limit = .*/memory_limit = 256M/" "$PHP_INI"
        sed -i "s/upload_max_filesize = .*/upload_max_filesize = 64M/" "$PHP_INI"
        sed -i "s/post_max_size = .*/post_max_size = 64M/" "$PHP_INI"
        sed -i "s/max_execution_time = .*/max_execution_time = 300/" "$PHP_INI"
        sed -i "s/;cgi.fix_pathinfo=1/cgi.fix_pathinfo=0/" "$PHP_INI"
    fi
    
    # Симлінк для сокета
    ln -sf /var/run/php/php${PHP_VERSION}-fpm.sock /var/run/php/php-fpm.sock
    
    systemctl enable php${PHP_VERSION}-fpm
    systemctl start php${PHP_VERSION}-fpm || systemctl restart php${PHP_VERSION}-fpm
    
    # Тестовий PHP файл
    cat > /var/www/html/index.php << 'PHPTEST'
<!DOCTYPE html>
<html>
<head><title>LEMP Test</title></head>
<body>
<h1>🎉 LEMP Stack працює!</h1>
<p>PHP версія: <?php echo phpversion(); ?></p>
<p>Сервер: <?php echo $_SERVER['SERVER_SOFTWARE'] ?? 'N/A'; ?></p>
<hr>
<h3>PHP Info:</h3>
<?php phpinfo(); ?>
</body>
</html>
PHPTEST
    
    log "PHP $PHP_VERSION встановлено успішно"
}

# Встановлення MySQL
install_mysql() {
    log "Встановлення MySQL..."
    
    export DEBIAN_FRONTEND=noninteractive
    
    apt-get install -y mysql-server mysql-client || error "Не вдалося встановити MySQL"
    
    systemctl enable mysql
    systemctl start mysql
    
    # Чекаємо поки MySQL запуститься
    sleep 3
    
    # Налаштовуємо root пароль
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
    warn "Не вдалося встановити пароль root для MySQL"
    
    mysql -u root -p"${MYSQL_ROOT_PASS}" -e "FLUSH PRIVILEGES;" 2>/dev/null || true
    
    log "MySQL встановлено успішно"
}

# Встановлення MariaDB
install_mariadb() {
    log "Встановлення MariaDB..."
    
    export DEBIAN_FRONTEND=noninteractive
    
    apt-get install -y mariadb-server mariadb-client || error "Не вдалося встановити MariaDB"
    
    systemctl enable mariadb
    systemctl start mariadb
    
    sleep 3
    
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
    warn "Не вдалося встановити пароль root для MariaDB"
    
    mysql -u root -p"${MYSQL_ROOT_PASS}" -e "FLUSH PRIVILEGES;" 2>/dev/null || true
    
    log "MariaDB встановлено успішно"
}

# Встановлення phpMyAdmin
install_phpmyadmin() {
    log "Встановлення phpMyAdmin..."
    
    # Завантажуємо phpMyAdmin
    PMA_VERSION="5.2.1"
    cd /tmp
    
    wget -q "https://files.phpmyadmin.net/phpMyAdmin/${PMA_VERSION}/phpMyAdmin-${PMA_VERSION}-all-languages.tar.gz" || {
        warn "Не вдалося завантажити phpMyAdmin, пробуємо через apt..."
        apt-get install -y phpmyadmin 2>/dev/null || warn "phpMyAdmin не встановлено"
        return
    }
    
    tar xzf "phpMyAdmin-${PMA_VERSION}-all-languages.tar.gz"
    rm -rf /usr/share/phpmyadmin
    mv "phpMyAdmin-${PMA_VERSION}-all-languages" /usr/share/phpmyadmin
    
    mkdir -p /usr/share/phpmyadmin/tmp
    chown -R www-data:www-data /usr/share/phpmyadmin
    chmod 755 /usr/share/phpmyadmin/tmp
    
    # Конфігурація
    BLOWFISH_SECRET=$(openssl rand -base64 32 | tr -d '/+=' | head -c 32)
    cp /usr/share/phpmyadmin/config.sample.inc.php /usr/share/phpmyadmin/config.inc.php
    sed -i "s/\$cfg\['blowfish_secret'\] = '';/\$cfg['blowfish_secret'] = '${BLOWFISH_SECRET}';/" /usr/share/phpmyadmin/config.inc.php
    
    # Nginx конфігурація
    cat > /etc/nginx/conf.d/phpmyadmin.conf << 'PMACONF'
server {
    listen 8080;
    server_name _;
    
    root /usr/share/phpmyadmin;
    index index.php;
    
    location / {
        try_files $uri $uri/ /index.php?$args;
    }
    
    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_pass unix:/var/run/php/php-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
    }
    
    location ~ /\.ht {
        deny all;
    }
}
PMACONF
    
    log "phpMyAdmin встановлено (порт 8080)"
}

# Встановлення Certbot
install_certbot() {
    log "Встановлення Certbot..."
    
    apt-get install -y certbot python3-certbot-nginx || warn "Не вдалося встановити Certbot"
    
    log "Certbot встановлено"
}

# Створення віртуального хоста
create_vhost() {
    local domain=$1
    
    if [[ -z "$domain" ]]; then
        warn "Домен не вказано, пропускаємо створення vhost"
        return
    fi
    
    log "Створення віртуального хоста для $domain..."
    
    mkdir -p /var/www/$domain/public
    chown -R www-data:www-data /var/www/$domain
    
    cat > /var/www/$domain/public/index.php << VHOSTINDEX
<!DOCTYPE html>
<html>
<head>
    <title>$domain</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 800px; margin: 50px auto; padding: 20px; }
        h1 { color: #2c3e50; }
        .success { color: #27ae60; font-size: 1.2em; }
        .info { background: #ecf0f1; padding: 15px; border-radius: 5px; margin: 20px 0; }
    </style>
</head>
<body>
    <h1>🎉 Вітаємо!</h1>
    <p class="success">Сайт <strong>$domain</strong> успішно налаштовано!</p>
    <div class="info">
        <p><strong>PHP:</strong> <?php echo phpversion(); ?></p>
        <p><strong>Сервер:</strong> <?php echo \$_SERVER['SERVER_SOFTWARE'] ?? 'Nginx'; ?></p>
        <p><strong>Document Root:</strong> <?php echo \$_SERVER['DOCUMENT_ROOT']; ?></p>
    </div>
</body>
</html>
VHOSTINDEX

    cat > /etc/nginx/sites-available/$domain << VHOSTCONF
server {
    listen 80;
    listen [::]:80;
    
    server_name $domain www.$domain;
    root /var/www/$domain/public;
    
    index index.php index.html;
    
    access_log /var/log/nginx/${domain}_access.log;
    error_log /var/log/nginx/${domain}_error.log;
    
    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }
    
    location ~ \.php\$ {
        include fastcgi_params;
        fastcgi_pass unix:/var/run/php/php-fpm.sock;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_index index.php;
    }
    
    location ~ /\. {
        deny all;
    }
}
VHOSTCONF

    ln -sf /etc/nginx/sites-available/$domain /etc/nginx/sites-enabled/$domain
    
    log "Віртуальний хост $domain створено"
}

# Фінальний звіт
show_summary() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║       LEMP Stack встановлено успішно! 🎉              ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BLUE}Встановлені компоненти:${NC}"
    nginx -v 2>&1 | sed 's/^/  Nginx: /'
    php -v 2>&1 | head -1 | sed 's/^/  PHP: /'
    echo "  Database: $DB_TYPE"
    echo ""
    echo -e "${YELLOW}Облікові дані БД:${NC}"
    echo "  Користувач: root"
    echo "  Пароль: $MYSQL_ROOT_PASS"
    echo ""
    
    if [[ "$INSTALL_PHPMYADMIN" == true ]]; then
        echo -e "${BLUE}phpMyAdmin:${NC} http://YOUR_SERVER_IP:8080"
        echo ""
    fi
    
    if [[ "$CREATE_SAMPLE_VHOST" == true && -n "$SAMPLE_DOMAIN" ]]; then
        echo -e "${BLUE}Віртуальний хост:${NC}"
        echo "  Домен: $SAMPLE_DOMAIN"
        echo "  Root: /var/www/$SAMPLE_DOMAIN/public"
        echo ""
    fi
    
    # Зберігаємо credentials
    cat > /root/.lemp_credentials << CREDS
LEMP Stack Credentials
======================
Database Root Password: $MYSQL_ROOT_PASS
Installation Date: $(date)
PHP Version: $PHP_VERSION
Database: $DB_TYPE
CREDS
    chmod 600 /root/.lemp_credentials
    
    echo -e "${YELLOW}Облікові дані збережено в: /root/.lemp_credentials${NC}"
    echo ""
    echo -e "${GREEN}Тест: curl http://localhost або відкрийте IP сервера в браузері${NC}"
}

# Головна функція
main() {
    check_root
    check_distro
    show_menu
    
    log "Початок встановлення LEMP Stack..."
    
    update_system
    install_nginx
    install_php
    
    if [[ "$DB_TYPE" == "mariadb" ]]; then
        install_mariadb
    else
        install_mysql
    fi
    
    if [[ "$INSTALL_PHPMYADMIN" == true ]]; then
        install_phpmyadmin
    fi
    
    if [[ "$INSTALL_CERTBOT" == true ]]; then
        install_certbot
    fi
    
    if [[ "$CREATE_SAMPLE_VHOST" == true && -n "$SAMPLE_DOMAIN" ]]; then
        create_vhost "$SAMPLE_DOMAIN"
    fi
    
    # Перезапуск сервісів
    log "Перезапуск сервісів..."
    nginx -t && systemctl restart nginx
    systemctl restart php${PHP_VERSION}-fpm
    
    show_summary
    
    log "Встановлення завершено!"
}

# Запуск
main "$@"
