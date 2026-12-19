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
    # SolarObjectPlugin.js is the active inverter plugin; deploy the MQTT plugin there
    if [ "$name" = "SolarObjectPlugin.js" ]; then
        printf '  %-50s -> %s\n' "mqtt-smart-plug-pv.plugin.txt" "$APP_DIR/$name"
        cat "$PLUGINS_DIR/mqtt-smart-plug-pv.plugin.txt" | ssh "$TOON" "cat > $APP_DIR/$name"
        printf '  %-50s -> %s\n' "mqtt-smart-plug-pv.plugin.txt" "$SRC_DIR/$name"
        cat "$PLUGINS_DIR/mqtt-smart-plug-pv.plugin.txt" | ssh "$TOON" "cat > $SRC_DIR/$name"
        continue
    fi
    push "$f" "$APP_DIR/$name"
    push "$f" "$SRC_DIR/$name"
done

# -- Fix onlinePluginFileName in settings so checkInvertersOnStart doesn't overwrite the plugin --
echo "\n-- Fixing plugin settings --"
ssh "$TOON" '
    SETTINGS=/mnt/data/tsc/solarpanel_userSettings.json
    if [ -f "$SETTINGS" ]; then
        sed -i "s/\"onlinePluginFileName\":\"\"/\"onlinePluginFileName\":\"mqtt-smart-plug-pv\"/" "$SETTINGS"
        echo "  onlinePluginFileName set to mqtt-smart-plug-pv"
    fi
'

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

# -- Preserve the custom Stroom nu V+P tile registration --
ssh "$TOON" '
QT_CONFIG=/mnt/data/qmf/config/config_qt-gui.xml
if [ -f "$QT_CONFIG" ] && ! grep -q "/qmf/qml/apps/solarPanel/StroomNuLagenTile.qml" "$QT_CONFIG"; then
	sed -i "s#<qtConfig>#<tile>\
   <package>qt-gui</package>\
   <uuid>25183a76-ba41-40fb-b166-9b6abfd95d3f</uuid>\
   <url>/qmf/qml/apps/solarPanel/StroomNuLagenTile.qml</url>\
   <page>0</page>\
   <position>2</position></tile><qtConfig>#" "$QT_CONFIG"
	echo "  restored Stroom nu V+P tile"
fi
'

# -- Restart services --
echo "\n-- Restarting qt-gui --"
ssh "$TOON" "kill \$(pgrep qt-gui) && echo done" || true

echo "\n-- Restarting mqtt-solar-bridge --"
ssh "$TOON" '
	for pid in $(ps -w | grep "[m]qtt-solar-brid" | awk "{print \$1}") $(ps -w | grep "[m]osquitto_sub" | awk "{print \$1}"); do
		kill $pid 2>/dev/null || true
	done
	rm -f /var/run/mqtt-solar-bridge.pid
	sleep 1
	/sbin/init q
'

echo "\n=== Deploy complete ==="
