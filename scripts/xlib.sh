# Sourced by every script that runs xrun. A fresh local library per invocation avoids
# reusing a corrupt or stale worklib (*F,DLNFS). Set XLIB_ROOT if /tmp is unsuitable.
rm -rf xcelium.d
XLIB_DIR=$(mktemp -d "${XLIB_ROOT:-/tmp}/fifo_xlib.XXXXXX") || { echo "ERROR: cannot create library directory"; exit 1; }
trap 'rm -rf "$XLIB_DIR"' EXIT
XLIB="$XLIB_DIR/xcelium.d"

show_first_error() {
  if [[ -f "$1" ]]; then
    grep -m1 -A4 -E '\*[EF],|UVM_(ERROR|FATAL) [^:]' "$1" || tail -n 15 "$1"
  else
    echo "no log was written; run xrun by hand to see the message"
  fi
}
