#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/lib.sh"
source "$HERE/../config.env"

IPA="${1:?usage: inject.sh <decrypted.ipa> <out.ipa>}"
OUT="${2:?usage: inject.sh <decrypted.ipa> <out.ipa>}"
WORK="$(mktemp -d)"

trap 'rm -rf "$WORK"' EXIT

log "unpacking"
unzip -q -o "$IPA" -d "$WORK/root" || die "not a valid ipa/zip"
APP=$(find "$WORK/root/Payload" -maxdepth 1 -name '*.app' -print -quit)
[ -n "$APP" ] || die "no .app inside Payload/"
[ -f "$APP/Info.plist" ] || die "no Info.plist"

BIN_NAME=$(plist_get "$APP/Info.plist" CFBundleExecutable)
BIN="$APP/$BIN_NAME"
[ -f "$BIN" ] || die "missing executable $BIN_NAME"

log "patching Info.plist"
OLD_ID=$(plist_get "$APP/Info.plist" CFBundleIdentifier)
plist_set "$APP/Info.plist" CFBundleIdentifier "${OLD_ID}.${BUNDLE_SUFFIX}"
plist_set "$APP/Info.plist" CFBundleDisplayName "$DISPLAY_NAME"
plist_set "$APP/Info.plist" CFBundleName "$DISPLAY_NAME"
plist_del "$APP/Info.plist" CFBundleSignature

# --- payload -------------------------------------------------------------
shopt -s nullglob
PAYLOAD=("$HERE/../payload"/*.dylib)
[ ${#PAYLOAD[@]} -gt 0 ] || die "payload/ is empty - add at least one .dylib"
shopt -u nullglob

mkdir -p "$APP/Frameworks"

FIRST_DYLIB=""
for src in "${PAYLOAD[@]}"; do
  base=$(basename "$src")
  # honour DYLD_NAME for the first (entry) dylib so the load command looks stock
  if [ -z "$FIRST_DYLIB" ] && [ "$base" != "CydiaSubstrate.dylib" ]; then
    base="${DYLD_NAME}.dylib"
    FIRST_DYLIB="$base"
  fi
  cp "$src" "$APP/Frameworks/$base"
  chmod 755 "$APP/Frameworks/$base"
  if [ "$STRIP_PAYLOAD" = "1" ]; then
    llvm-strip -x "$APP/Frameworks/$base" 2>/dev/null || strip -x "$APP/Frameworks/$base" 2>/dev/null || true
  fi
  fix_rpaths "$APP/Frameworks/$base"
  ok "staged $base"
done
[ -n "$FIRST_DYLIB" ] || die "no entry dylib selected"

log "wiring load command into $BIN_NAME"
insert_dylib --inplace --overwrite --strip-codesig \
  "@executable_path/Frameworks/$FIRST_DYLIB" "$BIN" >/dev/null || die "insert_dylib failed"
fix_rpaths "$BIN"

if [ "$STRIP_APP" = "1" ]; then
  llvm-strip --strip-all "$BIN" 2>/dev/null || true
fi

rm -rf "$APP/_CodeSignature" "$APP/SC_Info" "$APP/embedded.mobileprovision"

log "signing"
if [ -n "${P12_PATH:-}" ] && [ -n "${PROVISION_PATH:-}" ]; then
  zsign -k "$P12_PATH" -p "${P12_PASS:-}" -m "$PROVISION_PATH" \
        -b "$(plist_get "$APP/Info.plist" CFBundleIdentifier)" \
        -o "$OUT" "$APP" || die "zsign failed"
else
  ENT="$WORK/ent.plist"
  ldid -e "$BIN" > "$ENT" 2>/dev/null || printf '<?xml version="1.0"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>get-task-allow</key><true/><key>platform-application</key><true/><key>com.apple.private.security.no-container</key><true/></dict></plist>' > "$ENT"
  find "$APP" -type f -perm -111 -print0 | while IFS= read -r -d '' f; do
    ldid -S"$ENT" "$f" 2>/dev/null || true
  done
  ( cd "$WORK/root" && zip -qry "$OUT" Payload )
fi

[ -s "$OUT" ] || die "output missing"
ok "built $(basename "$OUT") ($(du -h "$OUT" | cut -f1))"
