#!/usr/bin/env bash

set -e -o pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
BACKUP_CONF_PATH="${BACKUP_CONF_PATH:-/etc/rustic/backup.toml}"
EXPECTED_PERMS="400"
PERMS=$(stat -c '%a' "$BACKUP_CONF_PATH")

if [[ "$PERMS" != "$EXPECTED_PERMS" ]]; then
  echo "$BACKUP_CONF_PATH permissions are $PERMS instead of $EXPECTED_PERMS; please execute \`sudo chmod $EXPECTED_PERMS $BACKUP_CONF_PATH\` before running the backup script"
  exit 1
fi

BACKUP_PATHS=(/etc /home /root)
if [[ -d /var/lib/docker ]]; then
  BACKUP_PATHS+=(/var/lib/docker)
  EXTRA_ARGS=(
    --glob='!/var/lib/docker/buildkit'
    --glob='!/var/lib/docker/image'
    --glob='!/var/lib/docker/network'
    --glob='!/var/lib/docker/overlay2'
    --glob='!/var/lib/docker/plugins'
    --glob='!/var/lib/docker/runtimes'
    --glob='!/var/lib/docker/swarm'
    --glob='!/var/lib/docker/tmp'
  )
else
  EXTRA_ARGS=()
fi

NO_COLOR=1 rustic --log-level=debug -P "$BACKUP_CONF_PATH" -P "$SCRIPT_DIR/rustic.toml" backup --no-scan "${BACKUP_PATHS[@]}" --tag=auto "${EXTRA_ARGS[@]}" 2>&1 \
  | awk '!/^\[DEBUG\] unchanged / { print; fflush() }'
