#!/bin/sh
# Deploy solarPanel and related components to the Toon.
# Run from the solarPanel repo root.
#
# Usage: ./deploy.sh [user@host]
# Default host: root@toon

set -e

TOON=${1:-root@toon}
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
PLUGINS_DIR="$SCRIPT_DIR/../solarpanel-plugins"
BRIDGE_DIR="$SCRIPT_DIR/../mqtt-solar-bridge"

APP_DIR=/qmf/qml/apps/solarPanel
SRC_DIR=/mnt/data/tsc/solar-app
WWW_DIR=/qmf/www/tsc

# Pipe a local file to the Toon
push() {
    local src=$1 dst=$2
    printf '  %-50s -> %s\n' "$(basename "$src")" "$dst"
    cat "$src" | ssh "$TOON" "cat > $dst"
}

echo "=== Deploying to $TOON ==="

# -- solarPanel app files (QML + JS) --
echo "\n-- App files --"
for f in "$SCRIPT_DIR"/*.qml "$SCRIPT_DIR"/*.js; do
    name=$(basename "$f")
    push "$f" "$APP_DIR/$name"
    push "$f" "$SRC_DIR/$name"
done

# -- Misc assets --
for f in version.txt Changelog.txt solarPanel.sh \
          solarpanel_merge_prod.txt solarpanel_merge_solar.txt; do
    [ -f "$SCRIPT_DIR/$f" ] && push "$SCRIPT_DIR/$f" "$SRC_DIR/$f" \
                             && push "$SCRIPT_DIR/$f" "$APP_DIR/$f"
done

# -- Plugin list and smart plug plugin --
echo "\n-- Plugin files --"
push "$PLUGINS_DIR/inverters.json"              "$WWW_DIR/inverters.json"
push "$PLUGINS_DIR/mqtt-smart-plug-pv.plugin.txt" "$WWW_DIR/mqtt-smart-plug-pv.plugin.txt"
push "$PLUGINS_DIR/mqtt-smart-plug-pv.plugin.txt" "$SRC_DIR/mqtt-smart-plug-pv.plugin.txt"

# -- mqtt-solar-bridge --
echo "\n-- mqtt-solar-bridge --"
push "$BRIDGE_DIR/mqtt-solar-bridge" "/mnt/data/tsc/mqtt-solar-bridge"
ssh "$TOON" "chmod +x /mnt/data/tsc/mqtt-solar-bridge && cp /mnt/data/tsc/mqtt-solar-bridge /usr/bin/mqtt-solar-bridge"

# -- Clear compiled QML/JS caches --
echo "\n-- Clearing caches --"
ssh "$TOON" "rm -f $APP_DIR/*.qmlc $APP_DIR/*.jsc && echo done"

# -- Restart services --
echo "\n-- Restarting qt-gui --"
ssh "$TOON" "kill \$(pgrep qt-gui) && echo done" || true

echo "\n-- Restarting mqtt-solar-bridge --"
ssh "$TOON" "kill \$(pgrep mosquitto_sub) 2>/dev/null && echo done" || true

echo "\n=== Deploy complete ==="
