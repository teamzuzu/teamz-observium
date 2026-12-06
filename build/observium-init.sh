#!/usr/bin/env bash
set -eo pipefail

function WriteLog() {
  echo "$(date +%Y-%m-%d\ %H:%M:%S) [$(basename ${0})] ${1}"
  return 0
}

# dynamically enforce timezone in container
if [ -n "${TZ}" ]; then
   WriteLog "Set timezone to '${TZ}'"
   if [ -f "/usr/share/zoneinfo/${TZ}" ]; then
      echo "${TZ}" > /etc/timezone
      ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime
   else
      WriteLog "Invalid specific $TZ timezone and use the default of `cat /etc/timezone` instead."
   fi
fi

query_database() {
   MYSQL_PWD="${OBSERVIUM_DB_PASS}" timeout 5s mysql \
      --host="${OBSERVIUM_DB_HOST}" \
      --user="${OBSERVIUM_DB_USER}" \
      --batch --skip-column-names \
      --execute="$1" \
      "${OBSERVIUM_DB_NAME}"
}

for (( count=1; count<=12; count++ )); do
   WriteLog "Check connection to observium database (attempt #${count})"
   if query_database 'SELECT 1' >/dev/null; then
      break
   fi
   if (( count == 12 )); then
      WriteLog "Database did not become available"
      exit 1
   fi
   sleep 5
done
WriteLog "Connection to observium database checked after ${count} attempts"

# ensure rrd data is always accessible
WriteLog "Set /opt/observium/rrd directory to www-data:www-data"
chown -R www-data:www-data "/opt/observium/rrd"

# On first run create the default schema
# Otherwise ensure the schema is up to date with the code
WriteLog "Init/Update database schema"
/opt/observium/discovery.php -u

# Keep the existing admin password on subsequent starts.
: "${OBSERVIUM_ADMIN_USER:?Set OBSERVIUM_ADMIN_USER}"
admin_name_hex=$(printf '%s' "${OBSERVIUM_ADMIN_USER}" | od -An -v -tx1 | tr -d '[:space:]')
admin_level_query="SELECT level FROM users WHERE username = CONVERT(0x${admin_name_hex} USING utf8mb4) AND type = 'mysql'"
admin_level=$(query_database "${admin_level_query}")
if [ -z "${admin_level}" ]; then
   : "${OBSERVIUM_ADMIN_PASS:?Set OBSERVIUM_ADMIN_PASS to create the admin account}"
   WriteLog "Add admin user"
   /opt/observium/adduser.php "${OBSERVIUM_ADMIN_USER}" "${OBSERVIUM_ADMIN_PASS}" 10
   admin_level=$(query_database "${admin_level_query}")
fi
if [[ ! "${admin_level}" =~ ^[0-9]+$ ]] || (( admin_level < 9 )); then
   WriteLog "Configured admin account is missing or lacks global admin privileges"
   exit 1
fi

# create a reusable environment for cronjobs
WriteLog "Build environment script for cronjobs"
(
   echo "export OBSERVIUM_ADMIN_USER=${OBSERVIUM_ADMIN_USER}"
   echo "export OBSERVIUM_ADMIN_PASS=${OBSERVIUM_ADMIN_PASS}"
   echo "export OBSERVIUM_DB_HOST=${OBSERVIUM_DB_HOST}"
   echo "export OBSERVIUM_DB_USER=${OBSERVIUM_DB_USER}"
   echo "export OBSERVIUM_DB_PASS=${OBSERVIUM_DB_PASS}"
   echo "export OBSERVIUM_DB_NAME=${OBSERVIUM_DB_NAME}"
   echo "export OBSERVIUM_BASE_URL=${OBSERVIUM_BASE_URL}"
) > "/opt/observium/observium-setenv.sh"
chmod 750 "/opt/observium/observium-setenv.sh"

exec /usr/bin/supervisord -c /etc/supervisord.conf
