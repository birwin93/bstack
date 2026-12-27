#!/bin/bash
# Prints the path of a pinned tool, installing it with mise first when it is missing.
#
#   tool.sh <axe|simslim|xcbeautify>
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
[[ $# -eq 1 ]] || { echo "usage: ${0##*/} <axe|simslim|xcbeautify>" >&2; exit 2; }
tool_path "$1"
