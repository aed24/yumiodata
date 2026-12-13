#!/bin/bash
# Yumio local environment: own MySQL (port 3307, data in .data/) + Laravel API and admin panel (port 8000).
#   ./yumio.sh start    start everything (Ctrl+C stops it)
#   ./yumio.sh reset    throw the demo data away and load it again
set -e
cd "$(dirname "$0")"
ROOT=$PWD; DATA=$ROOT/.data/mysql; SOCK=/tmp/yumio-3307.sock
mysql_root() { mysql --no-defaults --default-character-set=utf8mb4 -uroot -S "$SOCK" "$@"; }
running() { mysqladmin --no-defaults -uroot -S "$SOCK" ping >/dev/null 2>&1; }

start_db() {
  running && return
  if [ ! -d "$DATA" ]; then
    mkdir -p "$ROOT/.data"
    mysqld --no-defaults --initialize-insecure --datadir="$DATA" 2>"$ROOT/.data/mysql.log"
  fi
  # bind-address: only this computer can connect
  nohup mysqld --no-defaults --datadir="$DATA" --socket="$SOCK" --port=3307 --bind-address=127.0.0.1 --mysqlx=OFF \
    >>"$ROOT/.data/mysql.log" 2>&1 &
  for _ in $(seq 60); do running && break; sleep 0.5; done
  running || { echo "MySQL did not start, see .data/mysql.log"; exit 1; }
}
load_db() {
  echo "Loading database..."
  cat yumio-db/01_schema_ddl.sql yumio-db/02_data_seed.sql | mysql_root >/dev/null
  mysql_root -e "CREATE USER IF NOT EXISTS 'yumio'@'%' IDENTIFIED BY 'yumio_dev';
                 GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON yumio.* TO 'yumio'@'%';"
}
setup_api() {
  cd "$ROOT/yumio-api"
  [ -d vendor ] || composer install --no-interaction --quiet
  if [ ! -f .env ] || ! grep -q '^WEBHOOK_SECRET=.' .env; then
    sed -e "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" \
        -e "s/^WEBHOOK_SECRET=.*/WEBHOOK_SECRET=$(openssl rand -hex 32)/" .env.example > .env
    php artisan key:generate --quiet
  fi
  cd "$ROOT"
}

case "${1:-start}" in
  start)
    start_db
    trap 'mysqladmin --no-defaults -uroot -S "$SOCK" shutdown 2>/dev/null || true' EXIT
    mysql_root -e "USE yumio" 2>/dev/null || load_db
    setup_api
    echo "API          http://127.0.0.1:8000/api"
    echo "MySQL        127.0.0.1:3307, user root, no password   (for MySQL Workbench)"
    echo "Admin panel  http://127.0.0.1:8000/admin   (admin@example.com / yumio123)"
    cd yumio-api/public
    PHP_CLI_SERVER_WORKERS=6 php -d upload_max_filesize=100M -d post_max_size=110M -S 127.0.0.1:8000 \
      ../vendor/laravel/framework/src/Illuminate/Foundation/resources/server.php 2>>"$ROOT/.data/api.log"
    ;;
  reset)
    if running; then load_db; else start_db; load_db; mysqladmin --no-defaults -uroot -S "$SOCK" shutdown; fi
    echo "Demo data reloaded." ;;
  *) echo "Usage: ./yumio.sh start|reset"; exit 1 ;;
esac
