#!/bin/bash
set -euo pipefail
app="$1"
config="$2"
installed="$HOME/Applications/KKMenuFold.app"
if [[ -f "$config" ]]; then
    # Match the signer across renewals without tracking a personal certificate in Git.
    name_hash=$(plutil -extract nameSHA256 raw "$config")
    team=$(plutil -extract teamID raw "$config")
    bundle=$(plutil -extract bundleID raw "$config")
    if [[ ! "$team" =~ ^[A-Z0-9]{10}$ || ! "$bundle" =~ ^[a-zA-Z0-9.-]+$ ]]; then
        echo "Invalid teamID or bundleID in $config" >&2
        exit 1
    fi
    identity=""
    while read -r fingerprint common_name; do
        digest=$(printf '%s\n' "$common_name" | shasum -a 256 | awk '{print $1}')
        if [[ "$digest" == "$name_hash" ]]; then
            identity="$fingerprint"
            break
        fi
    done < <(/usr/bin/security find-identity -v -p codesigning |
        awk -F '"' '/"Apple Development: / {split($1, fields, " "); print fields[2], $2}')
    if [[ ! "$identity" =~ ^[0-9A-Fa-f]{40}$ ]]; then
        echo 'The configured Apple Development identity is missing or expired.' >&2
        exit 1
    fi
    codesign --force --sign "$identity" --timestamp=none "$app"
    codesign --verify --strict -R="identifier \"$bundle\" and anchor apple generic and certificate leaf[subject.OU] = \"$team\" and certificate leaf[field.1.2.840.113635.100.6.1.2] exists" "$app"
else
    echo 'Local ad hoc build. Accessibility may require approval after a rebuild.' >&2
    codesign --force --sign - "$app"
fi

# Never silently replace an installed certificate-signed app with a new identity.
if [[ -d "$installed" ]]; then
    codesign --verify --strict "$installed"
    old=$(codesign -dr - "$installed" 2>&1 | sed -nE 's/^(# )?designated => //p')
    if [[ "$old" != cdhash\ * ]]; then
        new=$(codesign -dr - "$app" 2>&1 | sed -n 's/^designated => //p')
        if [[ -z "$old" || -z "$new" ]]; then
            echo "Cannot match the installed signing identity. Check $config." >&2
            exit 1
        fi
        codesign --verify --strict -R="$old" "$app"
        codesign --verify --strict -R="$new" "$installed"
    fi
fi
