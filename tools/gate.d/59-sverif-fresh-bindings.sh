#!/usr/bin/env bash
set -euo pipefail
printf '\n== Independent fresh binding replay and sensitivity\n'
NUMCONV_FRESH_PROFILE=release node --test tools/sverif/test_fresh_bindings.mjs
