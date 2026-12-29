#!/bin/sh
team_id="$1"
security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | while IFS= read -r identity_name; do
    if security find-certificate -c "$identity_name" -p | openssl x509 -noout -subject | grep -q "OU=$team_id"; then
        echo "$identity_name"
        break
    fi
done
