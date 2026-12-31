#!/usr/bin/env bash
# The tool check of the gate. Source this file and call: require_tools NAME...
# A NAME is a program, "rust-target:TRIPLE", "perl-module:Module::Name" or "dir:PATH".
# The function names every missing item at one time, then returns 1.

require_tools() {
  local missing="" item
  for item in "$@"; do
    case "$item" in
      rust-target:*)
        rustup target list --installed 2>/dev/null | grep -qx "${item#rust-target:}" || missing="$missing ${item#rust-target:}(rust target)" ;;
      perl-module:*)
        perl "-M${item#perl-module:}" -e1 >/dev/null 2>&1 || missing="$missing ${item#perl-module:}(perl module)" ;;
      dir:*)
        [ -d "${item#dir:}" ] || missing="$missing ${item#dir:}(folder)" ;;
      *)
        command -v "$item" >/dev/null 2>&1 || missing="$missing $item" ;;
    esac
  done
  if [ -n "$missing" ]; then
    for item in $missing; do echo "MISSING TOOL: $item" >&2; done
    return 1
  fi
  return 0
}

# One program of a step: stops the gate when it is not installed.
have() { require_tools "$1" || exit 1; }
