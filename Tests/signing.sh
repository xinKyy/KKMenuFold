#!/bin/bash
set -euo pipefail
if [[ $# != 2 ]]; then
    echo "Usage: $0 old.app new.app" >&2
    exit 2
fi
requirement_for_app() {
    codesign -dr - "$1" 2>&1 | sed -n 's/^designated => //p'
}
hash_for_app() {
    codesign -dv --verbose=4 "$1" 2>&1 | sed -n 's/^CDHash=//p'
}
old=$(requirement_for_app "$1")
new=$(requirement_for_app "$2")
first=$(hash_for_app "$1")
second=$(hash_for_app "$2")
if [[ -z "$old" || -z "$new" || -z "$first" || -z "$second" || "$first" == "$second" ]]; then
    echo "Expected two distinct certificate-signed builds." >&2
    exit 1
fi
echo "$first -> $second"
codesign --verify --strict -R="$old" "$2"
codesign --verify --strict -R="$new" "$1"
echo "Different builds satisfy each other's designated requirements."
