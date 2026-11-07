import QtQuick 2.1
import qb.components 1.0

// "Stroom nu" in the stock Toon look: two layered bar columns (10 stripes each,
// like apps/graph/PowerList.qml) - V = usage, P = solar production.
Tile {
	id: root

	// Usage: same scaling as the stock tile (10 stripes = 3x the average).
	property int usage:      Math.max(0, parseInt(app.currentPower) + parseInt(app.currentUsage) - parseInt(app.currentPowerProd))
	property int usageAvg:   parseInt(app.powerAvgValue) > 0 ? parseInt(app.powerAvgValue) : 1000
	// Production: 10 stripes = the installed peak, set in the solar app's
	// config screen ("Opgesteld vermogen (Wp)").
	property int production:    Math.max(0, parseInt(app.currentPower))
	property int maxProduction: parseInt(app.wattPeak) > 0 ? parseInt(app.wattPeak) : 800

	// Production ramp: yellow at the bottom stripe to green at the top one.
	// Dimmed, it uses the stock (white) stripes like the usage column.
	function productionColor(i) {
		if (dimState) return dimmableColors["powerTileBar" + i];
		var t = i / 9.0;
		return Qt.rgba(0.98 + (0.18 - 0.98) * t, 0.78 + (0.62 - 0.78) * t, 0.08 + (0.24 - 0.08) * t, 1);
	}

	property int usageBars:      isNaN(usage) ? 0 : Math.min(10, Math.round(usage / (usageAvg / 3)))
	property int productionBars: isNaN(production) ? 0 : Math.min(10, Math.ceil(production / (maxProduction / 10)))

	property int barWidth:   Math.round(32 * horizontalScaling)
	property int barHeight:  Math.round(5 * verticalScaling)
	property int barSpacing: Math.round(3 * verticalScaling)

	onClicked: stage.openFullscreen("qrc:/apps/graph/GraphScreen.qml",
		{agreementType: "electricity", unitType: "energy", intervalType: "hours", consumption: true, production: true})

	Text {
		id: tileTitle
		color: dimmableColors.tileTitleColor
		text: "Stroom nu"
		anchors {
			baseline: parent.top
			baselineOffset: Math.round(30 * verticalScaling)
			horizontalCenter: parent.horizontalCenter
		}
		font.pixelSize: qfont.tileTitle
		font.family: qfont.regular.name
	}

	// "888 W", "1,2 kW" (Dutch decimal comma, like the rest of the Toon UI)
	function formatWatt(w) {
		if (isNaN(w)) return "-";
		if (w < 1000) return w + " W";
		return (w / 1000).toFixed(1).replace(".", ",") + " kW";
	}

	// Each column sits centred in its own half of the tile, with its value
	// directly underneath, so wide values like "1,7 kW" never collide.
	Item {
		id: usageHalf
		anchors { left: parent.left; right: parent.horizontalCenter; top: parent.top; bottom: parent.bottom }

		Column {
			anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
			anchors.horizontalCenterOffset: Math.round(8 * horizontalScaling)
			spacing: root.barSpacing
			rotation: 180
			Repeater {
				model: 10
				Rectangle {
					width: root.barWidth; height: root.barHeight; radius: height / 2
					color: root.usageBars > index ? dimmableColors["powerTileBar" + index] : dimmableColors.powerTileBarEmpty
				}
			}
		}

		Text {
			anchors {
				horizontalCenter: parent.horizontalCenter
				horizontalCenterOffset: Math.round(8 * horizontalScaling)
				baseline: parent.bottom
				baselineOffset: designElements.vMarginNeg16
			}
			font.pixelSize: qfont.tileText
			font.family: qfont.regular.name
			color: dimmableColors.tileTextColor
			text: root.formatWatt(root.usage)
		}
	}

	Item {
		id: productionHalf
		anchors { left: parent.horizontalCenter; right: parent.right; top: parent.top; bottom: parent.bottom }

		Column {
			anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
			anchors.horizontalCenterOffset: -Math.round(8 * horizontalScaling)
			spacing: root.barSpacing
			rotation: 180
			Repeater {
				model: 10
				Rectangle {
					width: root.barWidth; height: root.barHeight; radius: height / 2
					color: root.productionBars > index ? root.productionColor(index) : dimmableColors.powerTileBarEmpty
				}
			}
		}

		Text {
			anchors {
				horizontalCenter: parent.horizontalCenter
				horizontalCenterOffset: -Math.round(8 * horizontalScaling)
				baseline: parent.bottom
				baselineOffset: designElements.vMarginNeg16
			}
			font.pixelSize: qfont.tileText
			font.family: qfont.regular.name
			color: dimmableColors.tileTextColor
			text: root.formatWatt(root.production)
		}
	}
}
