#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd "$SCRIPT_DIR/.." && pwd)"
MIN_WORDS=0
args=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --min-words)
            [[ $# -ge 2 && "$2" =~ ^[0-9]+$ ]] || { echo "Invalid --min-words" >&2; exit 1; }
            MIN_WORDS="$2"; shift 2 ;;
        --*) echo "Unknown option: $1" >&2; exit 1 ;;
        *) args+=("$1"); shift ;;
    esac
done
[[ ${#args[@]} -le 2 ]] || { echo "Too many arguments" >&2; exit 1; }
INPUT_DIR="${args[0]:-$PROJECT/raw}"
OUTPUT_CSV="${args[1]:-$PROJECT/reports/stats.csv}"
[[ -d "$INPUT_DIR" ]] || { echo "Directory not found: $INPUT_DIR" >&2; exit 1; }
{
    echo 'filename,size_bytes,lines,words,unique_words,avg_word_len,top5_words,words_no_stop,hapax'
    for file in "$INPUT_DIR"/*.txt; do
        [[ -f "$file" ]] || continue
        python3 "$SCRIPT_DIR/analyze_file.py" "$file" --min-words "$MIN_WORDS"
    done
} > "$OUTPUT_CSV"
echo "Report saved: $OUTPUT_CSV" >&2
