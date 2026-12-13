#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="$SCRIPT_DIR/../processed"
TOP=5
STOPWORDS=""
POSITIONAL=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        --top|--stopwords)
            [[ $# -ge 2 ]] || { echo "Missing option value: $1" >&2; exit 1; }
            case "$1" in --top) TOP="$2";; --stopwords) STOPWORDS="$2";; esac
            shift 2 ;;
        --*) echo "Unknown option: $1" >&2; exit 1 ;;
        *) [[ "$POSITIONAL" == 0 ]] || { echo "Too many directories" >&2; exit 1; }
           DIR="$1"; POSITIONAL=1; shift ;;
    esac
done
[[ "$TOP" =~ ^[0-9]+$ ]] || { echo "Invalid --top: $TOP" >&2; exit 1; }
[[ -d "$DIR" ]] || { echo "Directory not found: $DIR" >&2; exit 1; }
[[ -z "$STOPWORDS" || -r "$STOPWORDS" ]] || { echo "Cannot read stopwords" >&2; exit 1; }
extra=()
[[ -z "$STOPWORDS" ]] || extra=(--stopwords "$STOPWORDS")
printf '"filename","size_bytes","lines","words","unique_words","avg_word_len","top5_words","words_no_stop","hapax"\n'
while IFS= read -r -d '' file; do
    [[ -f "$file" ]] || continue
    [[ -s "$file" ]] || { echo "Skipping empty: $file" >&2; continue; }
    [[ -r "$file" ]] || { echo "Cannot read: $file" >&2; continue; }
    case "$file" in
        *.txt) python3 "$SCRIPT_DIR/analyze_file.py" "$file" --top "$TOP" "${extra[@]}" ;;
        *) echo "Skipping unknown type: $file" >&2 ;;
    esac
done < <(find "$DIR" -maxdepth 1 -type f -print0 | sort -z)
