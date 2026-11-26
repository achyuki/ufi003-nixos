#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

EDL=${EDL:-edl}
WORK=${WORK:-$(mktemp -d)}

KEEP=(cdt sbl1 rpm tz sec modemst1 modemst2 fsc fsg devinfo)

log() { printf '\n==> %s\n' "$*"; }

log "checking device"
$EDL printgpt --memory=eMMC > /dev/null || {
  echo "cannot read the partition table; make sure the device is in 9008" >&2
  exit 1
}

log "reading partitions"
mkdir -p "$WORK/parts"
for p in "${KEEP[@]}"; do
  printf '    %-10s' "$p"
  $EDL r "$p" "$WORK/parts/$p.bin" --memory=eMMC > /dev/null
  stat -c '%s B' "$WORK/parts/$p.bin"
done

log "generating fixed layout"
python3 tools/ufi003-gpt.py "$WORK"
cat "$WORK/layout.txt"

log "writing primary GPT (LBA 0..33)"
$EDL ws 0 "$WORK/gpt-primary.bin" --memory=eMMC

log "writing backup GPT (LBA 7569375..)"
$EDL ws 7569375 "$WORK/gpt-backup.bin" --memory=eMMC

log "writing back partitions"
for p in "${KEEP[@]}"; do
  printf '    %-10s' "$p"
  $EDL w "$p" "$WORK/parts/$p.bin" --memory=eMMC | tail -1
done

log "done"
