#!/bin/sh
set -eu

if [ -r /proc/1/environ ]; then
  while IFS= read -r -d '' entry; do
    case "$entry" in
      MOODLE_*=*|MARIADB_*=*|MYSQL_*=*)
        export "$entry"
        ;;
    esac
  done < /proc/1/environ
fi

export MOODLE_DATAROOT="${MOODLE_DATAROOT:-/var/www/moodledata}"
exec /usr/local/bin/php /var/www/html/admin/cli/cron.php