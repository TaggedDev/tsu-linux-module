#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd "$SCRIPT_DIR/.." && pwd)"
R="$PROJECT/reports/task5"
mkdir -p "$R" "$PROJECT/logs"
crontab -l > "$R/crontab_before.txt" 2> "$R/crontab_before.stderr" || {
    grep -q 'no crontab' "$R/crontab_before.stderr" || exit 1
}
service cron status > "$R/cron_service.txt" 2>&1
date -Is > "$R/server_time.txt"
find "$PROJECT/processed" -maxdepth 1 -type f -name '*.txt' -mtime +30 -print > "$R/cleanup_preview.txt"
{
    cat "$R/crontab_before.txt"
    echo '# BEGIN TSU CORPUS PROJECT'
    echo 'PATH=/usr/local/bin:/usr/bin:/bin'
    echo "0 3 * * * $SCRIPT_DIR/pipeline.sh >> $PROJECT/logs/cron.log 2>&1"
    echo "0 4 * * 0 find $PROJECT/processed -maxdepth 1 -type f -name '*.txt' -mtime +30 -delete >> $PROJECT/logs/cleanup.log 2>&1"
    echo '# END TSU CORPUS PROJECT'
} > "$R/crontab_daily.txt"
sed 's/^0 3 \* \* \*/\* \* \* \* \*/' "$R/crontab_daily.txt" > "$R/crontab_test.txt"
restore() { crontab "$R/crontab_daily.txt"; }
trap restore EXIT
crontab "$R/crontab_test.txt"
crontab -l > "$R/crontab_test_installed.txt"
echo "Minute schedule installed: $(date -Is)"
sleep 150
restore
trap - EXIT
crontab -l > "$R/crontab_final.txt"
tail -100 "$PROJECT/logs/cron.log" > "$R/cron_test.log"
count="$(grep -c 'DONE: exit=0' "$R/cron_test.log" || true)"
[[ "$count" -ge 2 ]] || { echo "Expected at least two real cron executions, got $count" >&2; exit 1; }
printf 'Real successful cron runs: %s\nDaily schedule restored.\n' "$count" > "$R/verification.txt"
echo "TASK 5 COMPLETE: $count real successful cron executions"
