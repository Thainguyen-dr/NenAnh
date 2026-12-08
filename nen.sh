#!/bin/bash
# nen.sh <định dạng, cách nhau dấu phẩy: jpeg,png,heic,avif,tiff,gif,bmp,psd,giu> <cạnh dài px, 0 = giữ nguyên> <file/thư mục...>
FMTS="$1"; MAXD="$2"; shift 2
HERE="$(cd "$(dirname "$0")" && pwd)"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
count=0; pages=0; before=0; after=0

convert_one() { # src destdir basename srcext
  local f="$1" out="$2" base="$3" ext="$4" fmt oext
  for fmt in ${FMTS//,/ }; do
    if [ "$fmt" = "giu" ]; then
      case "$ext" in jpg|jpeg) fmt=jpeg;; png|heic|tiff|gif|bmp|avif) fmt=$ext;; heif) fmt=heic;; tif) fmt=tiff;; *) fmt=jpeg;; esac
    fi
    case "$fmt" in jpeg) oext=jpg;; *) oext=$fmt;; esac
    local sfmt=$fmt; [ "$fmt" = "psd" ] && sfmt=com.adobe.photoshop-image
    local args=(-s format "$sfmt")
    case "$fmt" in jpeg|heic|avif) args+=(-s formatOptions 70);; esac
    if [ "$MAXD" != "0" ]; then
      local w h m
      w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
      h=$(sips -g pixelHeight "$f" | awk '/pixelHeight/{print $2}')
      m=$w; [ "$h" -gt "$m" ] && m=$h
      [ "$m" -gt "$MAXD" ] && args+=(-Z "$MAXD")
    fi
    local dest="$out/$base.$oext"
    sips "${args[@]}" "$f" --out "$dest" >/dev/null 2>&1 || continue
    count=$((count+1)); after=$((after + $(stat -f%z "$dest")))
  done
}

process() {
  local f="$1"
  local ext="${f##*.}"; ext=$(echo "$ext" | tr 'A-Z' 'a-z')
  local dir base; dir=$(dirname "$f"); base=$(basename "$f"); base="${base%.*}"
  case "$ext" in
    pdf)
      local out="$dir/Đã nén/$base"; mkdir -p "$out"
      local pd="$TMP/$base"; rm -rf "$pd"; mkdir -p "$pd"
      local n; n=$(osascript -l JavaScript "$HERE/pdf2png.js" "$f" "$pd" "$base" 2>/dev/null)
      pages=$((pages + ${n:-0})); before=$((before + $(stat -f%z "$f")))
      for p in "$pd"/*.png; do [ -e "$p" ] || continue; local b; b=$(basename "$p" .png); convert_one "$p" "$out" "$b" png; done ;;
    jpg|jpeg|png|heic|heif|tif|tiff|bmp|gif|webp|avif)
      local out="$dir/Đã nén"; mkdir -p "$out"
      before=$((before + $(stat -f%z "$f")))
      convert_one "$f" "$out" "$base" "$ext" ;;
  esac
}
for p in "$@"; do
  if [ -d "$p" ]; then
    while IFS= read -r -d '' f; do process "$f"; done < <(find "$p" -maxdepth 1 -type f -print0)
  else process "$p"; fi
done
msg="Đã tạo $count ảnh"
[ "$pages" -gt 0 ] && msg="$msg (bung $pages trang PDF)"
echo "$msg: $((before/1024)) KB → $((after/1024)) KB"
