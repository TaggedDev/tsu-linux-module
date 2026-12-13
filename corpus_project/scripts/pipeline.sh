#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd "$SCRIPT_DIR/.." && pwd)"
RAW="$PROJECT/raw"; PROC="$PROJECT/processed"; REP="$PROJECT/reports"; LOGS="$PROJECT/logs"
mkdir -p "$PROC" "$REP" "$LOGS"
LOG="$LOGS/pipeline_$(date +%F).log"
exec > >(tee -a "$LOG") 2>&1
log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }
conversion_rc=0
step_convert() {
    log "Step 1: conversion"
    "$SCRIPT_DIR/convert_corpus.sh" "$RAW" "$PROC" || conversion_rc=$?
    [[ "$conversion_rc" == 0 || "$conversion_rc" == 2 ]] || return "$conversion_rc"
}
step_stats() {
    log "Step 2: statistics"
    "$SCRIPT_DIR/corpus_report.sh" "$PROC" --top 10 --stopwords "$SCRIPT_DIR/stopwords.txt" > "$REP/stats.csv"
}
step_summary() {
    log "Step 3: summary"
    python3 - "$PROC" "$REP/stats.csv" "$REP/summary.txt" <<'PY'
import csv, sys
from pathlib import Path
from datetime import datetime
proc, stats, output = map(Path, sys.argv[1:])
with stats.open(encoding='utf-8', newline='') as stream:
    rows = list(csv.DictReader(stream))
errors = len((proc / 'errors.log').read_text(encoding='utf-8').splitlines())
summary = (f"Report: {datetime.now().astimezone().isoformat()}\n"
           f"Processed text files: {len(list(proc.glob('*.txt')))}\n"
           f"Files in CSV (empty files skipped): {len(rows)}\n"
           f"Total words: {sum(int(row['words']) for row in rows)}\n"
           f"Conversion errors: {errors}\n")
output.write_text(summary, encoding='utf-8')
print(summary, end='')
PY
}
main() {
    step_convert
    step_stats
    step_summary
    log "DONE: exit=$conversion_rc"
    return "$conversion_rc"
}
main "$@"
