#!/usr/bin/env bash

set -e -o pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <source_repo_toml> <offsite_repo_toml>"
  exit 1
fi

SOURCE_CONF_PATH=$1
OFFSITE_CONF_PATH=$2

EXPECTED_PERMS="400"

for CONF in "$SOURCE_CONF_PATH" "$OFFSITE_CONF_PATH"; do
  if [[ ! -f "$CONF" ]]; then
    echo "$CONF does not exist"
    exit 1
  fi
  PERMS=$(stat -c '%a' "$CONF")
  if [[ "$PERMS" != "$EXPECTED_PERMS" ]]; then
    echo "$CONF permissions are $PERMS instead of $EXPECTED_PERMS; please execute \`sudo chmod $EXPECTED_PERMS $CONF\` before running the backup script"
    exit 1
  fi
done

BACKUP_TAG=auto
KEEP_LAST=7

RETENTION_DAYS=7
RETENTION_WEEKS=4
RETENTION_MONTHS=6
RETENTION_YEARS=2

# Only copy the newest snapshots each run; older history is expected to
# already be present offsite from a one-time initial full copy, and the
# forget policy below prunes it in place without needing to re-copy it.
readarray -t LATEST_SNAPSHOT_IDS < <(
  rustic -P "$SOURCE_CONF_PATH" snapshots --filter-tags=$BACKUP_TAG --json |
    grep -oP '"id":"\K[0-9a-f]+' | tail -n "$KEEP_LAST"
)

echo "Copying snapshots from $SOURCE_CONF_PATH to $OFFSITE_CONF_PATH..."
if [[ ${#LATEST_SNAPSHOT_IDS[@]} -gt 0 ]]; then
  rustic -P "$SOURCE_CONF_PATH" copy --target "$OFFSITE_CONF_PATH" "${LATEST_SNAPSHOT_IDS[@]}"
fi

rustic -P "$OFFSITE_CONF_PATH" forget \
  --filter-tags=$BACKUP_TAG \
  --prune \
  --keep-daily=$RETENTION_DAYS \
  --keep-weekly=$RETENTION_WEEKS \
  --keep-monthly=$RETENTION_MONTHS \
  --keep-yearly=$RETENTION_YEARS

rustic -P "$OFFSITE_CONF_PATH" check
