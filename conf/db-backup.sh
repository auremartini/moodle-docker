#!/bin/sh
set -eu

DB_HOST="${MYSQL_HOST:-moodle_docker-db}"
DB_NAME="${MYSQL_DATABASE:-moodle}"
DB_USER="${MYSQL_USER:-}"
DB_PASS="${MYSQL_PASSWORD:-}"

INTERVAL_SEC="${BACKUP_INTERVAL_SEC:-86400}"
KEEP_DAILY="${BACKUP_KEEP_DAILY:-7}"
KEEP_WEEKLY="${BACKUP_KEEP_WEEKLY:-4}"
KEEP_MONTHLY="${BACKUP_KEEP_MONTHLY:-12}"
KEEP_YEARLY="${BACKUP_KEEP_YEARLY:-5}" # 0 = illimitati

BASE_DIR="/backups"
DAILY_DIR="$BASE_DIR/daily"
WEEKLY_DIR="$BASE_DIR/weekly"
MONTHLY_DIR="$BASE_DIR/monthly"
YEARLY_DIR="$BASE_DIR/yearly"

mkdir -p "$DAILY_DIR" "$WEEKLY_DIR" "$MONTHLY_DIR" "$YEARLY_DIR"

if command -v mariadb-dump >/dev/null 2>&1; then
  DUMP_BIN="mariadb-dump"
else
  DUMP_BIN="mysqldump"
fi

prune_dir() {
  dir="$1"
  keep="$2"
  prefix="$3"

  # keep <= 0 significa nessuna rotazione (utile per yearly se vuoi tenerli tutti)
  if [ "$keep" -le 0 ] 2>/dev/null; then
    return 0
  fi

  # Ordina dal più recente al più vecchio e cancella dall'eccedenza in poi
  ls -1t "$dir/${prefix}_"*.sql.gz 2>/dev/null | awk "NR > $keep" | xargs -r rm -f
}

while true; do
  NOW_DATE=$(date +%F)          # YYYY-MM-DD
  STAMP=$(date +%F_%H%M)        # YYYY-MM-DD_HHMM
  DOW=$(date +%u)               # 1=Lun .. 7=Dom
  DOM=$(date +%d)               # 01..31
  DOY=$(date +%j)               # 001..366

  PREFIX="${DB_NAME}"
  DAILY_FILE="$DAILY_DIR/${PREFIX}_${STAMP}.sql.gz"
  TMP_FILE="$DAILY_DIR/.${PREFIX}_${STAMP}.sql.gz.tmp"

  echo "[$(date -Iseconds)] Avvio dump di '$DB_NAME' da '$DB_HOST'..."
  MYSQL_PWD="$DB_PASS" "$DUMP_BIN" -h "$DB_HOST" -u "$DB_USER" \
    --single-transaction --quick --routines --triggers "$DB_NAME" \
    | gzip -9 > "$TMP_FILE"

  test -s "$TMP_FILE"
  mv "$TMP_FILE" "$DAILY_FILE"
  echo "[$(date -Iseconds)] Salvato daily: $DAILY_FILE"

  # Promozioni GFS (copia/hardlink dal daily appena verificato)
  if [ "$DOW" -eq 7 ]; then
    cp -f "$DAILY_FILE" "$WEEKLY_DIR/${PREFIX}_${NOW_DATE}.sql.gz"
    echo "[$(date -Iseconds)] Promosso a weekly: ${PREFIX}_${NOW_DATE}.sql.gz"
  fi

  if [ "$DOM" = "01" ]; then
    cp -f "$DAILY_FILE" "$MONTHLY_DIR/${PREFIX}_${NOW_DATE}.sql.gz"
    echo "[$(date -Iseconds)] Promosso a monthly: ${PREFIX}_${NOW_DATE}.sql.gz"
  fi

  if [ "$DOY" = "001" ]; then
    cp -f "$DAILY_FILE" "$YEARLY_DIR/${PREFIX}_${NOW_DATE}.sql.gz"
    echo "[$(date -Iseconds)] Promosso a yearly: ${PREFIX}_${NOW_DATE}.sql.gz"
  fi

  # Rotazione
  prune_dir "$DAILY_DIR"   "$KEEP_DAILY"   "$PREFIX"
  prune_dir "$WEEKLY_DIR"  "$KEEP_WEEKLY"  "$PREFIX"
  prune_dir "$MONTHLY_DIR" "$KEEP_MONTHLY" "$PREFIX"
  prune_dir "$YEARLY_DIR"  "$KEEP_YEARLY"  "$PREFIX"

  sleep "$INTERVAL_SEC"
done