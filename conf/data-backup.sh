#!/bin/sh
set -eu

SRC_DIR="${MOODLEDATA_SRC:-/moodledata}"
BASE_DIR="/backups"
DAILY_DIR="$BASE_DIR/daily"
WEEKLY_DIR="$BASE_DIR/weekly"
MONTHLY_DIR="$BASE_DIR/monthly"
YEARLY_DIR="$BASE_DIR/yearly"

INTERVAL_SEC="${DATA_BACKUP_INTERVAL_SEC:-86400}"
KEEP_DAILY="${DATA_BACKUP_KEEP_DAILY:-7}"
KEEP_WEEKLY="${DATA_BACKUP_KEEP_WEEKLY:-4}"
KEEP_MONTHLY="${DATA_BACKUP_KEEP_MONTHLY:-12}"
KEEP_YEARLY="${DATA_BACKUP_KEEP_YEARLY:-5}" # 0 = illimitati

PREFIX="moodledata"

mkdir -p "$DAILY_DIR" "$WEEKLY_DIR" "$MONTHLY_DIR" "$YEARLY_DIR"

prune_dir() {
  dir="$1"
  keep="$2"
  prefix="$3"

  if [ "$keep" -le 0 ] 2>/dev/null; then
    return 0
  fi

  ls -1t "$dir/${prefix}_"*.tar.gz 2>/dev/null | awk "NR > $keep" | xargs -r rm -f
}

while true; do
  NOW_DATE=$(date +%F)
  STAMP=$(date +%F_%H%M)
  DOW=$(date +%u) # 1=Lun .. 7=Dom
  DOM=$(date +%d) # 01..31
  DOY=$(date +%j) # 001..366

  DAILY_FILE="$DAILY_DIR/${PREFIX}_${STAMP}.tar.gz"
  TMP_FILE="$DAILY_DIR/.${PREFIX}_${STAMP}.tar.gz.tmp"

  echo "[$(date -Iseconds)] Avvio archivio moodledata da '$SRC_DIR'..."
  tar -czf "$TMP_FILE" \
    --exclude='cache' \
    --exclude='localcache' \
    --exclude='sessions' \
    --exclude='temp' \
    --exclude='muc' \
    --exclude='trashdir' \
    -C "$SRC_DIR" .

  test -s "$TMP_FILE"
  mv "$TMP_FILE" "$DAILY_FILE"
  echo "[$(date -Iseconds)] Salvato daily: $DAILY_FILE"

  if [ "$DOW" -eq 7 ]; then
    cp -f "$DAILY_FILE" "$WEEKLY_DIR/${PREFIX}_${NOW_DATE}.tar.gz"
    echo "[$(date -Iseconds)] Promosso a weekly: ${PREFIX}_${NOW_DATE}.tar.gz"
  fi

  if [ "$DOM" = "01" ]; then
    cp -f "$DAILY_FILE" "$MONTHLY_DIR/${PREFIX}_${NOW_DATE}.tar.gz"
    echo "[$(date -Iseconds)] Promosso a monthly: ${PREFIX}_${NOW_DATE}.tar.gz"
  fi

  if [ "$DOY" = "001" ]; then
    cp -f "$DAILY_FILE" "$YEARLY_DIR/${PREFIX}_${NOW_DATE}.tar.gz"
    echo "[$(date -Iseconds)] Promosso a yearly: ${PREFIX}_${NOW_DATE}.tar.gz"
  fi

  prune_dir "$DAILY_DIR"   "$KEEP_DAILY"   "$PREFIX"
  prune_dir "$WEEKLY_DIR"  "$KEEP_WEEKLY"  "$PREFIX"
  prune_dir "$MONTHLY_DIR" "$KEEP_MONTHLY" "$PREFIX"
  prune_dir "$YEARLY_DIR"  "$KEEP_YEARLY"  "$PREFIX"

  sleep "$INTERVAL_SEC"
done