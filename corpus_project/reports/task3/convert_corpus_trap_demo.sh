#!/usr/bin/env bash
# No set -e: an individual failure must not stop the remaining corpus.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INPUT_DIR="${1:-$SCRIPT_DIR/../raw}"
OUTPUT_DIR="${2:-$SCRIPT_DIR/../processed}"
trap 'echo "Unexpected failure at line $LINENO" >&2' ERR
log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }
for cmd in iconv file find sort mktemp cp mv; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Missing command: $cmd" >&2; exit 1; }
done
[[ -d "$INPUT_DIR" && -r "$INPUT_DIR" ]] || { echo "Invalid input directory" >&2; exit 1; }
mkdir -p "$OUTPUT_DIR" || exit 1
[[ "$(cd "$INPUT_DIR" && pwd)" != "$(cd "$OUTPUT_DIR" && pwd)" ]] || { echo "Input equals output" >&2; exit 1; }
ERROR_LOG="$OUTPUT_DIR/errors.log"
: > "$ERROR_LOG" || exit 1
false
ok=0; fail=0; skipped=0
while IFS= read -r -d '' file; do
    base="${file##*/}"
    target="$OUTPUT_DIR/$base"
    if [[ -f "$target" && ! "$file" -nt "$target" ]]; then
        skipped=$((skipped+1)); log "SKIP: $base"; continue
    fi
    tmp="$(mktemp "$OUTPUT_DIR/.convert.XXXXXX")" || exit 1
    detail="$(mktemp "$OUTPUT_DIR/.error.XXXXXX")" || exit 1
    enc="$(file --mime-encoding -b "$file")"
    rc=0
    if [[ "$enc" == utf-8 || "$enc" == us-ascii || ! -s "$file" ]]; then
        cp -- "$file" "$tmp" 2>"$detail" || rc=$?
    else
        iconv -f WINDOWS-1251 -t UTF-8 "$file" -o "$tmp" 2>"$detail" || rc=$?
    fi
    if (( rc == 0 )); then
        mv -- "$tmp" "$target" 2>"$detail" || rc=$?
    fi
    if (( rc == 0 )); then
        ok=$((ok+1)); log "OK ($enc): $base"
    else
        fail=$((fail+1))
        message="$(tr '\n' ' ' < "$detail")"
        printf '%s | code %s | %s\n' "$file" "$rc" "$message" >> "$ERROR_LOG"
        log "ERROR: $base (code $rc)"
    fi
    rm -f -- "$tmp" "$detail"
done < <(find "$INPUT_DIR" -maxdepth 1 -type f -name '*.txt' -print0 | sort -z)
log "SUMMARY: success=$ok errors=$fail skipped=$skipped"
(( fail == 0 )) || exit 2
exit 0
