#!/bin/bash
# nen.sh <định dạng: jpeg|png|heic|giu> <cạnh dài px, 0 = giữ nguyên> <file/thư mục...>
FMT="$1"; MAXD="$2"; shift 2
count=0; before=0; after=0
process() {
  local f="$1"
  local ext="${f##*.}"; ext=$(echo "$ext" | tr 'A-Z' 'a-z')
  case "$ext" in jpg|jpeg|png|heic|heif|tif|tiff|bmp|gif|webp) ;; *) return;; esac
  local dir=$(dirname "$f"); local base=$(basename "$f"); base="${base%.*}"
  local out="$dir/Đã nén"; mkdir -p "$out"
  local fmt="$FMT"; local oext
  if [ "$fmt" = "giu" ]; then
    case "$ext" in jpg|jpeg) fmt=jpeg;; png) fmt=png;; heic|heif) fmt=heic;; *) fmt=jpeg;; esac
  fi
  case "$fmt" in jpeg) oext=jpg;; png) oext=png;; heic) oext=heic;; esac
  local dest="$out/$base.$oext"
  local args=(-s format "$fmt")
  [ "$fmt" = "jpeg" ] || [ "$fmt" = "heic" ] && args+=(-s formatOptions 70)
  if [ "$MAXD" != "0" ]; then
    local w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    local h=$(sips -g pixelHeight "$f" | awk '/pixelHeight/{print $2}')
    local m=$w; [ "$h" -gt "$m" ] && m=$h
    [ "$m" -gt "$MAXD" ] && args+=(-Z "$MAXD")
  fi
  sips "${args[@]}" "$f" --out "$dest" >/dev/null 2>&1 || return
  count=$((count+1))
  before=$((before + $(stat -f%z "$f"))); after=$((after + $(stat -f%z "$dest")))
}
for p in "$@"; do
  if [ -d "$p" ]; then
    while IFS= read -r -d '' f; do process "$f"; done < <(find "$p" -maxdepth 1 -type f -print0)
  else process "$p"; fi
done
echo "Đã nén $count ảnh: $((before/1024)) KB → $((after/1024)) KB"
