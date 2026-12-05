#!/usr/bin/env bash
set -euo pipefail

die() { printf '\033[31m[!] %s\033[0m\n' "$*" >&2; exit 1; }
log() { printf '\033[36m[*] %s\033[0m\n' "$*"; }
ok()  { printf '\033[32m[+] %s\033[0m\n' "$*"; }

plist_get() {
  python3 - "$1" "$2" <<'EOF'
import plistlib, sys
d = plistlib.load(open(sys.argv[1], 'rb'))
for k in sys.argv[2].split('.'):
    d = d[k]
print(d)
EOF
}

plist_set() {
  python3 - "$1" "$2" "$3" <<'EOF'
import plistlib, sys
p, key, val = sys.argv[1], sys.argv[2], sys.argv[3]
d = plistlib.load(open(p, 'rb'))
cur = d
parts = key.split('.')
for k in parts[:-1]:
    cur = cur.setdefault(k, {})
cur[parts[-1]] = val
plistlib.dump(d, open(p, 'wb'))
EOF
}

plist_del() {
  python3 - "$1" "$2" <<'EOF'
import plistlib, sys
p = sys.argv[1]
d = plistlib.load(open(p, 'rb'))
d.pop(sys.argv[2], None)
plistlib.dump(d, open(p, 'wb'))
EOF
}

# Point every @rpath/@loader_path reference at the app's own Frameworks dir.
fix_rpaths() {
  local bin="$1"
  local int
  int=$(command -v llvm-install-name-tool || command -v llvm-install-name-tool-14 || command -v llvm-install-name-tool-15 || true)
  [ -n "$int" ] || return 0
  while read -r rp; do
    [ -n "$rp" ] || continue
    "$int" -delete_rpath "$rp" "$bin" 2>/dev/null || true
  done < <("$int" -l "$bin" 2>/dev/null | awk '/path /{print $2}')
  while read -r dep; do
    [ -n "$dep" ] || continue
    local base; base=$(basename "$dep")
    "$int" -change "$dep" "@executable_path/Frameworks/$base" "$bin" 2>/dev/null || true
  done < <("$int" -l "$bin" 2>/dev/null | awk '/@rpath\/|@loader_path\//{print $2}')
}
