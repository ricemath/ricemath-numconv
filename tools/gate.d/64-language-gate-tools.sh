#!/usr/bin/env bash
set -euo pipefail

bin="$PWD/target/language-gate-tools/bin"
mkdir -p "$bin"
for name in bash dirname readlink; do
  ln -sf "$(command -v "$name")" "$bin/$name"
done

scripts=(kotlin/gate.sh php/gate.sh swift/gate.sh vb/gate.sh)
tools=(kotlinc php swift dotnet)
for index in "${!scripts[@]}"; do
  script="${scripts[$index]}"
  tool="${tools[$index]}"
  if output=$(PATH="$bin" bash "$PWD/$script" 2>&1); then
    status=0
  else
    status=$?
  fi
  if [ "$status" -ne 1 ]; then
    echo "FAILED: $script exited with status $status, expected 1" >&2
    exit 1
  fi
  expected="MISSING TOOL: $tool"
  found=false
  while IFS= read -r line; do
    if [ "$line" = "$expected" ]; then
      found=true
      break
    fi
  done <<< "$output"
  if [ "$found" != true ]; then
    echo "FAILED: $script did not print '$expected'" >&2
    exit 1
  fi
done
if grep -nE 'S[K]IPPED' "${scripts[@]}"; then
  echo "FAILED: a language gate still has a skipped check" >&2
  exit 1
fi
echo "Language gate scripts fail with their missing tool named"
