#!/bin/sh
set -e
safekey="$1"
env_file=$(mktemp)
remove_what_this_run_left() {
    rm -f "$env_file"
    if "$safekey" has safeKey-verify dummy > /dev/null; then
        echo "a step failed. Remove the dummy item: press Delete, touch the sensor"
        "$safekey" delete safeKey-verify dummy || echo "the dummy item safeKey-verify / dummy is still stored"
    fi
}
trap remove_what_this_run_left EXIT
echo "1/5 store: type any dummy value, press Save, touch the sensor"
"$safekey" safeKey-verify dummy
echo "2/5 show: touch the sensor, then press Done"
"$safekey" show safeKey-verify dummy
echo "3/5 list: touch the sensor"
"$safekey" list | grep -qx "safeKey-verify dummy"
echo "4/5 run: touch the sensor"
echo 'VERIFY=safekey://safeKey-verify/dummy' > "$env_file"
"$safekey" run --env-file "$env_file" -- /bin/sh -c 'test -n "$VERIFY"'
echo "5/5 delete: press Delete, touch the sensor"
"$safekey" delete safeKey-verify dummy
if "$safekey" has safeKey-verify dummy > /dev/null; then
    echo "verify failed: the dummy item still exists"
    exit 1
fi
echo "verify ok"
