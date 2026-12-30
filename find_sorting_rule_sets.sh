#!/usr/bin/env bash
set -euo pipefail

ROOT="${1:-$HOME/Documents/2026/screenshots}"
FILES=(rules_url.txt rules_full.txt rules_combo.txt)

if [[ ! -d "$ROOT" ]]; then
    echo "Directory not found: $ROOT" >&2
    exit 1
fi

get_mtime() {
    local file="$1"
    if stat -c %Y "$file" >/dev/null 2>&1; then
        stat -c %Y "$file"
    else
        stat -f %m "$file"
    fi
}

format_epoch() {
    local epoch="$1"
    if date -d "@$epoch" '+%Y-%m-%d %H:%M:%S' >/dev/null 2>&1; then
        date -d "@$epoch" '+%Y-%m-%d %H:%M:%S'
    else
        date -r "$epoch" '+%Y-%m-%d %H:%M:%S'
    fi
}

# Collect unique directories that contain at least one of the target files.
declare -A dir_seen=()
while IFS= read -r -d '' filepath; do
    dir_seen["$(dirname "$filepath")"]=1
done < <(find "$ROOT" -type f \( -name 'rules_url.txt' -o -name 'rules_full.txt' -o -name 'rules_combo.txt' \) -print0)

records=()

for dir in "${!dir_seen[@]}"; do
    complete=1
    max_mtime=0
    member_lines=""

    for name in "${FILES[@]}"; do
        target="$dir/$name"
        if [[ ! -f "$target" ]]; then
            complete=0
            break
        fi
        mtime="$(get_mtime "$target")"
        if (( mtime > max_mtime )); then
            max_mtime="$mtime"
        fi
        member_lines+="    $(format_epoch "$mtime")  $target"$'\n'
    done

    if (( complete == 1 )); then
        # Tab-delimited: <max_epoch>\t<encoded_dir>\t<block>
        # Store base64 of member_lines to keep sorting clean and newline-safe.
        encoded="$(printf '%s' "$member_lines" | base64 -w 0 2>/dev/null || printf '%s' "$member_lines" | base64 | tr -d '\n')"
        records+=("${max_mtime}"$'\t'"${dir}"$'\t'"${encoded}")
    fi
done

if (( ${#records[@]} == 0 )); then
    echo "No complete matching sets found under: $ROOT"
    exit 0
fi

printf '%s\n' "${records[@]}" | sort -t$'\t' -k1,1nr | while IFS=$'\t' read -r max_mtime dir encoded; do
    printf 'SET  %s  %s\n' "$(format_epoch "$max_mtime")" "$dir"
    printf '%s' "$encoded" | base64 -d
done
