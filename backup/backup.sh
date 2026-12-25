#!/usr/bin/env bash

set -e -o pipefail

BACKUP_CONF_PATH="${BACKUP_CONF_PATH:-/etc/backup.conf}"
EXPECTED_PERMS="400"
PERMS=$(stat -c '%a' "$BACKUP_CONF_PATH")

if [[ "$PERMS" != "$EXPECTED_PERMS" ]]; then
  echo "$BACKUP_CONF_PATH permissions are $PERMS instead of $EXPECTED_PERMS; please execute \`sudo chmod $EXPECTED_PERMS $BACKUP_CONF_PATH\` before running the backup script"
  exit 1
fi

source "$BACKUP_CONF_PATH"
export RESTIC_REPOSITORY RESTIC_PASSWORD
if [[ -v AWS_ACCESS_KEY_ID ]]; then
  export AWS_ACCESS_KEY_ID
fi
if [[ -v AWS_SECRET_ACCESS_KEY ]]; then
  export AWS_SECRET_ACCESS_KEY
fi

BACKUP_TAG=auto

BACKUP_PATHS=(/etc /home /root)
BACKUP_EXCLUDES=(
  --exclude='/home/*/projects/'
  --exclude='/home/*/Projects/'
  --exclude='/home/*/Programs/'
  --exclude='/home/*/Games/'
  --exclude='/home/*/.local/share'
  --exclude='/home/*/Videos/'
  --exclude='/home/*/.cache'
  --exclude='/home/*/Downloads/'
  --exclude='/home/*/.debug/'
  --exclude='/home/*/.rustup/'
  --exclude='/home/*/.cargo/'
  --exclude='/home/*/Music/'
  --exclude='/home/*/.npm'
  --exclude='/home/*/.copilot/logs'
  --exclude='/home/*/.wine/drive_c/windows'
  # Flatpak app caches
  --exclude='/home/*/.var/app/*/cache'
  # Chromium/Electron app caches
  --exclude='/home/*/.config/*/Cache'
  --exclude='/home/*/.config/*/Code Cache'
  --exclude='/home/*/.config/*/GPUCache'
  --exclude='/home/*/.config/*/DawnGraphiteCache'
  --exclude='/home/*/.config/*/DawnWebGPUCache'
  --exclude='/home/*/.config/*/Service Worker/CacheStorage'
  # Firefox telemetry, sync logs, and per-site Cache API storage
  --exclude='/home/*/.mozilla/firefox/*/datareporting'
  --exclude='/home/*/.mozilla/firefox/*/saved-telemetry-pings'
  --exclude='/home/*/.mozilla/firefox/*/weave/logs'
  --exclude='/home/*/.mozilla/firefox/*/storage/default/*/cache'
  # Utterly broken stuff
  --exclude='/home/*/.config/discord/'  # stores executables and assets all over the place
)
if [[ -d /var/lib/docker ]]; then
  BACKUP_PATHS+=(/var/lib/docker)
  BACKUP_EXCLUDES+=(--exclude='/var/lib/docker/overlay2')
fi

restic \
  backup \
  "${BACKUP_PATHS[@]}" \
  -vv \
  --one-file-system \
  --no-scan \
  --tag=$BACKUP_TAG \
  "${BACKUP_EXCLUDES[@]}" \
  --exclude-caches \
  | awk '!/^unchanged / { print; fflush() }'
