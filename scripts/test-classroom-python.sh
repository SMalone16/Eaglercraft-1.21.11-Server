#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/classroom-python.sh"
export CLASSROOM_PYTHON_REPAIR=0
classroom_require_python
good="$CLASSROOM_PYTHON_BIN"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin"
printf '%s\n' '#!/usr/bin/env bash' 'echo "ModuleNotFoundError: No module named shutil" >&2' 'exit 1' > "$work/bin/python3"
chmod +x "$work/bin/python3"
# Broken preferred interpreter and poisoned Python environment must not block
# either zipfile or shutil when another working interpreter is available.
export CLASSROOM_PYTHON_BIN="$work/bin/python3"
export PATH="$work/bin:$PATH"
export PYTHONHOME="$work/missing-home" PYTHONPATH="$work/missing-path"
classroom_require_python
[ "$CLASSROOM_PYTHON_BIN" != "$work/bin/python3" ]
classroom_python -c 'import shutil, zipfile; assert shutil.__file__ and zipfile.__file__'
# An explicitly broken interpreter must fail the health check.
if classroom_python_healthy "$work/bin/python3"; then
  echo "Broken interpreter was incorrectly accepted" >&2
  exit 1
fi
echo "Classroom Python fallback and isolation fixture passed."
