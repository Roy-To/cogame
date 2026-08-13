#!/usr/bin/env bash
set -euo pipefail

version="${1:-}"
if [[ ! "$version" =~ ^v([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
  echo "Release version must match vMAJOR.MINOR.PATCH: ${version:-<empty>}" >&2
  exit 1
fi

for component in "${BASH_REMATCH[@]:1}"; do
  if [[ "$component" != "0" && "$component" == 0* ]]; then
    echo "Release version components must not contain leading zeroes: $version" >&2
    exit 1
  fi
done

printf '%s\n' "${version#v}"
