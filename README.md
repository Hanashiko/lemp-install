# 🚀 LEMP Stack Auto-Installer

[![Ubuntu](https://img.shields.io/badge/Ubuntu-20.04%20|%2022.04%20|%2024.04-orange?logo=ubuntu)](https://ubuntu.com/)
[![Nginx](https://img.shields.io/badge/Nginx-latest-green?logo=nginx)](https://nginx.org/)
[![PHP](https://img.shields.io/badge/PHP-8.1%20|%208.2%20|%208.3-777BB4?logo=php)](https://php.net/)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)](https://mysql.com/)
[![MariaDB](https://img.shields.io/badge/MariaDB-10.11-003545?logo=mariadb)](https://mariadb.org/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Інтерактивний bash-скрипт для автоматичного розгортання LEMP стеку (Linux, Nginx, MySQL/MariaDB, PHP) на Ubuntu серверах.

![LEMP Installer Demo](https://img.shields.io/badge/demo-interactive-brightgreen)

## 📋 Зміст

- [Можливості](#-можливості)
- [Вимоги](#-вимоги)
- [Швидкий старт](#-швидкий-старт)
- [Використання](#-використання)
- [Опції встановлення](#-опції-встановлення)
- [Структура файлів](#-структура-файлів)
- [Після встановлення](#-після-встановлення)
- [Усунення несправностей](#-усунення-несправностей)
- [Внесок у проєкт](#-внесок-у-проєкт)
- [Ліцензія](#-ліцензія)

## ✨ Можливості

- 🎯 **Інтерактивне меню** — простий вибір компонентів
- 🔄 **Вибір версії PHP** — підтримка 8.1, 8.2, 8.3
- 🗄️ **MySQL або MariaDB** — на ваш вибір
- 🔐 **Автоматична генерація паролів** — безпечні випадкові паролі
- 📊 **phpMyAdmin** — опціональне встановлення
- 🔒 **Let's Encrypt SSL** — автоматичне налаштування Certbot
- 🌐 **Віртуальні хости** — створення готових конфігурацій
- 📝 **Детальне логування** — всі дії записуються в лог
- ⚡ **Оптимізована конфігурація** — gzip, кешування, безпека

## 📌 Вимоги

- **ОС:** Ubuntu 20.04 / 22.04 / 24.04 LTS
- **Права:** root або sudo
- **RAM:** мінімум 512 MB (рекомендовано 1 GB+)
- **Диск:** мінімум 2 GB вільного місця
- **Мережа:** доступ до інтернету

## 🚀 Швидкий старт

### Один рядок для встановлення:

```bash
curl -sL https://raw.githubusercontent.com/Hanashiko/lemp-install/master/main.sh | sudo bash
```

### Або крок за кроком:

```bash
# Клонуємо репозиторій
git clone https://github.com/Hanashiko/lemp-install.git

# Переходимо в директорію
cd lemp-install

# Робимо скрипт виконуваним
chmod +x main.sh

# Запускаємо
sudo ./main.sh
```

## 📖 Використання

Після запуску скрипта ви побачите інтерактивне меню:

```
╔═══════════════════════════════════════════════════════╗
║         LEMP Stack Installer for Ubuntu               ║
╠═══════════════════════════════════════════════════════╣
║  L - Linux (Ubuntu)                                   ║
║  E - Nginx (Engine-X)                                 ║
║  M - MySQL/MariaDB                                    ║
║  P - PHP                                              ║
╚═══════════════════════════════════════════════════════╝

Оберіть опції встановлення:

1. Версія PHP:
   1) PHP 8.1
   2) PHP 8.2
   3) PHP 8.3 (рекомендовано)
   Ваш вибір [3]:
```

Просто відповідайте на запитання, і скрипт зробить все автоматично.

## ⚙️ Опції встановлення

| Опція | Опис | За замовчуванням |
|-------|------|------------------|
| **PHP версія** | 8.1 / 8.2 / 8.3 | 8.3 |
| **База даних** | MySQL 8.0 / MariaDB 10.11 | MySQL |
| **Пароль БД** | Власний або автогенерація | Автогенерація |
| **phpMyAdmin** | Веб-інтерфейс для БД | Ні |
| **Certbot** | SSL сертифікати Let's Encrypt | Ні |
| **Віртуальний хост** | Готова конфігурація для домену | Ні |

## 📁 Структура файлів

Після встановлення:

```
/
├── etc/
│   ├── nginx/
│   │   ├── nginx.conf              # Головний конфіг Nginx
│   │   ├── sites-available/        # Доступні сайти
│   │   │   └── default
│   │   └── sites-enabled/          # Активні сайти
│   │       └── default -> ../sites-available/default
│   └── php/
│       └── 8.3/
│           └── fpm/
│               ├── php.ini         # Конфігурація PHP
│               └── pool.d/
│                   └── www.conf    # Налаштування PHP-FPM
├── var/
│   ├── www/
│   │   ├── html/                   # Document root за замовчуванням
│   │   │   └── index.php
│   │   └── example.com/            # Віртуальний хост (якщо створено)
│   │       └── public/
│   └── log/
│       ├── nginx/                  # Логи Nginx
│       └── lemp-install.log        # Лог встановлення
└── root/
    └── .lemp_credentials           # Збережені паролі
```

## 🔧 Після встановлення

### Перевірка статусу сервісів

```bash
# Nginx
sudo systemctl status nginx

# PHP-FPM
sudo systemctl status php8.3-fpm

# MySQL
sudo systemctl status mysql

# MariaDB (якщо обрано)
sudo systemctl status mariadb
```

### Перевірка роботи

Відкрийте в браузері:
- **Головна сторінка:** `http://YOUR_SERVER_IP`
- **phpMyAdmin:** `http://YOUR_SERVER_IP:8080` (якщо встановлено)

### Отримання SSL сертифіката

```bash
# Для одного домену
sudo certbot --nginx -d example.com

# Для домену з www
sudo certbot --nginx -d example.com -d www.example.com

# Автоматичне оновлення (вже налаштовано)
sudo certbot renew --dry-run
```

### Створення нового віртуального хоста

```bash
# Створюємо директорію
sudo mkdir -p /var/www/newsite.com/public
sudo chown -R www-data:www-data /var/www/newsite.com

# Створюємо конфіг
sudo nano /etc/nginx/sites-available/newsite.com

# Активуємо
sudo ln -s /etc/nginx/sites-available/newsite.com /etc/nginx/sites-enabled/

# Перевіряємо та перезапускаємо
sudo nginx -t && sudo systemctl reload nginx
```

### Корисні команди

```bash
# Перезапуск Nginx
sudo systemctl restart nginx

# Перезапуск PHP-FPM
sudo systemctl restart php8.3-fpm

# Тест конфігурації Nginx
sudo nginx -t

# Перегляд логів
sudo tail -f /var/log/nginx/error.log

# Перегляд паролю БД
sudo cat /root/.lemp_credentials
```

## 🛠️ Усунення несправностей

### Nginx не запускається

```bash
# Перевірте синтаксис конфігурації
sudo nginx -t

# Перегляньте логи
sudo journalctl -u nginx -n 50
```

### PHP не працює

```bash
# Перевірте статус PHP-FPM
sudo systemctl status php8.3-fpm

# Перевірте сокет
ls -la /var/run/php/php-fpm.sock

# Перегляньте логи
sudo tail -f /var/log/php8.3-fpm.log
```

### Помилка 502 Bad Gateway

```bash
# Зазвичай проблема з PHP-FPM сокетом
sudo systemctl restart php8.3-fpm

# Перевірте права на сокет
sudo chmod 666 /var/run/php/php8.3-fpm.sock
```

### MySQL: доступ заборонено

```bash
# Скиньте пароль root
sudo mysql
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'new_password';
FLUSH PRIVILEGES;
exit;
```

### Порт 80 зайнятий

```bash
# Знайдіть процес
sudo lsof -i :80

# Або
sudo netstat -tlnp | grep :80
```

## 📊 Встановлені PHP модулі

Скрипт автоматично встановлює наступні модулі PHP:

| Модуль | Опис |
|--------|------|
| `php-fpm` | FastCGI Process Manager |
| `php-cli` | Командний рядок PHP |
| `php-mysql` | Підтримка MySQL/MariaDB |
| `php-curl` | HTTP запити |
| `php-gd` | Обробка зображень |
| `php-mbstring` | Багатобайтові рядки |
| `php-xml` | Робота з XML |
| `php-zip` | Робота з архівами |
| `php-bcmath` | Математичні операції |
| `php-intl` | Інтернаціоналізація |
| `php-opcache` | Кешування байт-коду |

## 🤝 Внесок у проєкт

Внески вітаються! Ось як ви можете допомогти:

1. **Fork** репозиторію
2. Створіть **branch** для вашої фічі (`git checkout -b feature/amazing-feature`)
3. **Commit** ваші зміни (`git commit -m 'Add amazing feature'`)
4. **Push** до branch (`git push origin feature/amazing-feature`)
5. Відкрийте **Pull Request**

### Ідеї для покращення

- [ ] Підтримка Debian
- [ ] Підтримка CentOS/Rocky Linux
- [ ] Автоматичне налаштування UFW firewall
- [ ] Встановлення Composer
- [ ] Встановлення Node.js
- [ ] Режим silent для автоматизації
- [ ] Backup конфігурації перед встановленням

## 📜 Ліцензія

Цей проєкт ліцензовано під [MIT License](LICENSE).

## 🔗 Пов'язані проєкти

- [LAMP Installer](https://github.com/Hanashiko/lamp-install) — Apache замість Nginx
