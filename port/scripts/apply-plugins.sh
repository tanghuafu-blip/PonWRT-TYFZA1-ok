#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Apply / verify the plugin list (port/configs/plugins.conf), the same way
# plugins.conf works in ZWRT-Build-now.
#
#   apply-plugins.sh <openwrt-checkout>          # write selections into .config
#   apply-plugins.sh --check <openwrt-checkout>  # verify a defconfig result
#
# One package name per line:
#   luci-app-ttyd        -> CONFIG_PACKAGE_luci-app-ttyd=y
#   -luci-app-lucky      -> # CONFIG_PACKAGE_luci-app-lucky is not set
#   # anything           -> ignored (comment)
# A trailing "# ..." after the name is treated as a comment.
set -eu
export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

MODE=apply
if [ "${1:-}" = "--check" ]; then
    MODE=check
    shift
fi

PORT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TREE=${1:?Usage: apply-plugins.sh [--check] /path/to/openwrt-checkout}
CONF=$PORT/configs/plugins.conf

[ -f "$CONF" ] || {
    echo "No configs/plugins.conf; keeping the default package selection"
    exit 0
}

entries=$(sed -e 's/\r$//' -e 's/#.*$//' "$CONF" | awk 'NF { print $1 }')

if [ -z "$entries" ]; then
    echo "configs/plugins.conf is empty; keeping the default package selection"
    exit 0
fi

if [ "$MODE" = apply ]; then
    for entry in $entries; do
        case "$entry" in
            -*) option=${entry#-}; setting="# CONFIG_PACKAGE_$option is not set" ;;
            *)  option=${entry#+}; setting="CONFIG_PACKAGE_$option=y" ;;
        esac
        sed -i "/^CONFIG_PACKAGE_$option=/d; /^# CONFIG_PACKAGE_$option is not set$/d" "$TREE/.config"
        printf '%s\n' "$setting" >> "$TREE/.config"
        echo "  [plugins.conf] $setting"
    done
    exit 0
fi

# --check: every entry must survive `make defconfig`, otherwise the build would
# silently ship without the plugin (the usual reason a package "does not appear").
missing=
for entry in $entries; do
    case "$entry" in
        -*) option=${entry#-}
            grep -qxF "# CONFIG_PACKAGE_$option is not set" "$TREE/.config" ||
                grep -qxF "CONFIG_PACKAGE_$option=y" "$TREE/.config" || missing="$missing $option" ;;
        *)  option=${entry#+}
            grep -qxF "CONFIG_PACKAGE_$option=y" "$TREE/.config" || missing="$missing $option" ;;
    esac
done

if [ -n "$missing" ]; then
    echo "ERROR: plugins.conf entries missing from .config after defconfig:$missing" >&2
    echo "       Most likely the package does not exist in the installed feeds." >&2
    echo "       Check: ./scripts/feeds search <名称>, 或把包放进 port/packages/ 后重跑" >&2
    exit 1
fi

echo "[OK] plugins.conf selections are all present in .config"
