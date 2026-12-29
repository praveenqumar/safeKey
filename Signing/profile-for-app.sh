#!/bin/sh
team_id="$1"
bundle_id="$2"
profiles_folder="$3"
now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
for profile in "$profiles_folder"/*; do
    decoded=$(security cms -D -i "$profile" 2>/dev/null) || continue
    field() { printf '%s' "$decoded" | plutil -extract "$1" raw - 2>/dev/null; }
    [ "$(field Platform.0)" = "OSX" ] || continue
    application_id=$(field 'Entitlements.com\.apple\.application-identifier')
    [ "$application_id" = "$team_id.$bundle_id" ] || [ "$application_id" = "$team_id.*" ] || continue
    [ "$(field ExpirationDate)" \> "$now" ] || continue
    echo "$profile"
    break
done
