#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../ConnectIQ"
: "${CIQ_KEY:?Set CIQ_KEY to the path of your Garmin developer key (.der)}"
if [[ ! -r "$CIQ_KEY" ]]; then
  echo 'CIQ_KEY must point to a readable developer key. Use an absolute path.' >&2
  exit 1
fi
mkdir -p ../build
monkeyc -f monkey.jungle -d fr255 -o ../build/BENI.PRG -y "$CIQ_KEY" -r -w
