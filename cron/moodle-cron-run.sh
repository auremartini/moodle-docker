#!/bin/sh
set -eu

if [ -r /etc/moodle-cron.env ]; then
  . /etc/moodle-cron.env
fi

export MOODLE_DATAROOT="${MOODLE_DATAROOT:-/var/www/moodledata}"
exec /usr/local/bin/php /var/www/html/admin/cli/cron.php