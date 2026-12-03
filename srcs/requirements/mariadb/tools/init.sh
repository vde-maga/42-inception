#!/bin/sh
set -e

DATADIR=/var/lib/mysql
INIT_SQL=/tmp/mariadb-init.sql

if [ ! -d "${DATADIR}/mysql" ]; then
    echo "Initializing MariaDB data directory..."
    mariadb-install-db --user=mysql --datadir="${DATADIR}" > /dev/null

    DB_ROOT_PASSWORD=$(tr -d '\n' < /run/secrets/db_root_password)
    DB_PASSWORD=$(tr -d '\n' < /run/secrets/db_password)

    echo "Writing provisioning SQL..."
    umask 077
    cat > "${INIT_SQL}" <<EOSQL
DELETE FROM mysql.global_priv WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DELETE FROM mysql.global_priv WHERE User='';
DELETE FROM mysql.proxies_priv WHERE User='';
DELETE FROM mysql.db WHERE Db LIKE 'test%';
DROP DATABASE IF EXISTS test;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOSQL
    chown mysql:mysql "${INIT_SQL}"

    echo "Starting MariaDB (provisioning via init-file)..."
    exec mariadbd --user=mysql --datadir="${DATADIR}" --init-file="${INIT_SQL}"
fi

rm -f "${INIT_SQL}"
echo "Starting MariaDB..."
exec mariadbd --user=mysql --datadir="${DATADIR}"
