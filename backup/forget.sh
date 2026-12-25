#!/usr/bin/env bash

set -e -o pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <repo_toml>"
  exit 1
fi

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
BACKUP_CONF_PATH=$1

EXPECTED_PERMS="400"
PERMS=$(stat -c '%a' "$BACKUP_CONF_PATH")

if [[ "$PERMS" != "$EXPECTED_PERMS" ]]; then
  echo "$BACKUP_CONF_PATH permissions are $PERMS instead of $EXPECTED_PERMS; please execute \`sudo chmod $EXPECTED_PERMS $BACKUP_CONF_PATH\` before running the backup script"
  exit 1
fi

rustic -P "$BACKUP_CONF_PATH" -P "$SCRIPT_DIR/rustic.toml" forget
rustic -P "$BACKUP_CONF_PATH" check
