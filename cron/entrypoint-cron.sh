#!/bin/sh
set -eu

/usr/local/bin/php -r '
  $prefixes = ["MOODLE_", "MARIADB_", "MYSQL_"];
  foreach ($_ENV + getenv() as $k => $v) {
    if (!is_string($k) || !is_string($v)) {
      continue;
    }
    foreach ($prefixes as $p) {
      if (str_starts_with($k, $p)) {
        echo "export " . $k . "=" . escapeshellarg($v) . "\n";
        break;
      }
    }
  }
' > /etc/moodle-cron.env

chown root:www-data /etc/moodle-cron.env
chmod 0640 /etc/moodle-cron.env

exec sh -c 'cron && tail -F /var/log/cron/cron.log'