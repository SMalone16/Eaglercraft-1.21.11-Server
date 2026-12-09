#!/usr/bin/env bash
# Shared isolated Python runtime for classroom scripts. Source this file.
# No pip packages needed. Never copy modules between Python versions.
classroom_python_healthy() {
  [ -x "$1" ] && "$1" -I -c 'import shutil, zipfile, pathlib, tempfile, re, stat, filecmp, json, os, io, zlib; b=io.BytesIO(); z=zipfile.ZipFile(b,"w",compression=zipfile.ZIP_DEFLATED); z.writestr("probe","ok"); z.close(); assert zipfile.ZipFile(b).read("probe")==b"ok"' >/dev/null 2>&1
}

classroom_find_python() {
  local candidate
  # Preserve a previously validated interpreter, then try every PATH candidate
  # and standard system locations. -I ignores PYTHONHOME/PYTHONPATH and user site.
  while IFS= read -r candidate; do
    [ -n "$candidate" ] || continue
    if classroom_python_healthy "$candidate"; then
      CLASSROOM_PYTHON_BIN="$candidate"
      export CLASSROOM_PYTHON_BIN
      return 0
    fi
  done < <(printf '%s\n' "${CLASSROOM_PYTHON_BIN:-}"; type -aP python3 || true; printf '%s\n' /usr/local/bin/python3 /usr/bin/python3; for candidate in /usr/local/bin/python3.[0-9]* /usr/bin/python3.[0-9]*; do [[ "$candidate" =~ /python3\.[0-9]+$ ]] && printf '%s\n' "$candidate"; done)
  return 1
}

classroom_repair_python() {
  # Only repair the installed Debian/Ubuntu Python stdlib package, in a
  # Codespace (or if explicitly requested). Never upgrade Python versions or
  # change unrelated packages deliberately.
  [ "${CLASSROOM_PYTHON_REPAIR:-${CODESPACES:-false}}" = 1 ] || [ "${CLASSROOM_PYTHON_REPAIR:-${CODESPACES:-false}}" = true ] || return 1
  command -v apt-get >/dev/null 2>&1 && command -v dpkg-query >/dev/null 2>&1 || return 1
  local version package installed
  version="$(readlink -f /usr/bin/python3)" || return 1
  version="${version##*/}"
  [[ "$version" =~ ^python3\.[0-9]+$ ]] || return 1
  package="lib${version}-stdlib"
  installed="$(dpkg-query -W -f='${Version}' "$package" 2>/dev/null)" || return 1
  [ -n "$installed" ] || return 1
  local -a elevate=()
  if [ "$(id -u)" -ne 0 ]; then
    command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null || return 1
    elevate=(sudo -n)
  fi
  echo "Python standard library is incomplete; repairing installed $package in this Codespace..." >&2
  "${elevate[@]}" apt-get update -qq >&2 &&
    "${elevate[@]}" apt-get install -y --reinstall --no-remove "$package=$installed" >&2
}

classroom_require_python() {
  if classroom_find_python; then return 0; fi
  if classroom_repair_python && classroom_find_python; then return 0; fi
  echo "ERROR: No usable Python 3 interpreter with its standard library (shutil, zipfile, etc.)." >&2
  echo "On Debian 12 / Codespaces (Python 3.11), repair with:" >&2
  echo "  sudo apt-get update && sudo apt-get install --reinstall libpython3.11-stdlib" >&2
  echo "Or rebuild the Codespace container. No classroom world files were changed by this check." >&2
  return 1
}

classroom_python() {
  if [ -z "${CLASSROOM_PYTHON_BIN:-}" ]; then classroom_require_python || return 1; fi
  "$CLASSROOM_PYTHON_BIN" -I "$@"
}
