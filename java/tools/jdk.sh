#!/usr/bin/env bash
# Check that the JAVA_HOME of the setup-java step holds a JDK that supports the final Foreign Function and Memory API.
set -euo pipefail
[ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/javac" ] || { echo "JAVA_HOME has no javac" >&2; exit 1; }
version=$("$JAVA_HOME/bin/javac" -version 2>&1)
major=${version#javac }; major=${major%%.*}; major=${major%%-*}
if [[ "$major" =~ ^[0-9]+$ ]] && [ "$major" -ge 22 ]; then
  exit 0
fi
echo "Java 22 or later is required" >&2
exit 1
