#!/usr/bin/env bash
# Select a runner JDK that supports the final Foreign Function and Memory API.
set -euo pipefail
for candidate in "${JAVA_HOME_25_X64:-}" "${JAVA_HOME_25_ARM64:-}" "${JAVA_HOME_25_AARCH64:-}" "${JAVA_HOME:-}"; do
  [ -n "$candidate" ] && [ -x "$candidate/bin/javac" ] || continue
  version=$("$candidate/bin/javac" -version 2>&1)
  major=${version#javac }; major=${major%%.*}; major=${major%%-*}
  if [[ "$major" =~ ^[0-9]+$ ]] && [ "$major" -ge 22 ]; then
    echo "JAVA_HOME=$candidate" >> "$GITHUB_ENV"
    echo "$candidate/bin" >> "$GITHUB_PATH"
    exit 0
  fi
done
echo "Java 22 or later is required on this runner" >&2
exit 1
