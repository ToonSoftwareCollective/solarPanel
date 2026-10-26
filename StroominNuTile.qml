import QtQuick 2.1
import qb.components 1.0

Tile {
	id: root
	property bool dimState: screenStateController.dimmedColors

	property int usage:      Math.max(0, parseInt(app.currentPower) + parseInt(app.currentUsage) - parseInt(app.currentPowerProd))
	property int production: Math.max(0, parseInt(app.currentPower))
	property int maxUsage:      3000
	property int maxProduction: 5000

	property real usagePct:      Math.min(1.0, usage      / maxUsage)
	property real productionPct: Math.min(1.0, production / maxProduction)

	property color usageColor:      Qt.hsla(0.33 * (1.0 - usagePct),      1.0, 0.40, 1)
	property color productionColor: Qt.hsla(0.10 + 0.23 * productionPct,  1.0, 0.40, 1)

	onClicked: stage.openFullscreen("qrc:/apps/graph/GraphScreen.qml")

	// ── title ───────────────────────────────────────────────────────────
	Text {
		id: tileTitle
		anchors {
			baseline: parent.top
			baselineOffset: 30
			horizontalCenter: parent.horizontalCenter
		}
		font { family: qfont.regular.name; pixelSize: qfont.tileTitle }
		color: dimmableColors.tileTitleColor
		text: "Stroom nu"
	}

	// ── usage bar (left) ────────────────────────────────────────────────
	Item {
		id: usageBarArea
		anchors {
			left:   parent.left
			leftMargin: Math.round(parent.width * 0.15)
			right:  parent.horizontalCenter
			rightMargin: Math.round(parent.width * 0.08)
			top:    tileTitle.bottom; topMargin: isNxt ? 10 : 7
			bottom: valueRow.top;     bottomMargin: isNxt ? 6 : 4
		}

		// track
		Rectangle {
			id: usageTrack
			anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; bottom: labelV.top; bottomMargin: 3 }
			width: isNxt ? 18 : 13
			radius: width / 2
			color: dimState ? "#555" : "#ddd"
		}

		// level fill (bottom up)
		Rectangle {
			anchors { left: usageTrack.left; right: usageTrack.right; bottom: usageTrack.bottom }
			height: usageTrack.height * root.usagePct
			radius: usageTrack.radius
			color: root.usageColor
		}

		// animated drops (fall downward)
		Repeater {
			model: 3
			Rectangle {
				width: usageTrack.width + 2; height: width; radius: width / 2
				color: root.usageColor
				visible: usage > 0
				x: usageTrack.x - 1
				NumberAnimation on y {
					from: usageTrack.y
					to:   usageTrack.y + usageTrack.height - height
					duration: 1400
					loops: Animation.Infinite
					running: usage > 0
				}
				Component.onCompleted: y = usageTrack.y + (index / 3.0) * (usageTrack.height - height)
			}
		}

		// label below track
		Text {
			id: labelV
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
			text: "V"
			font { family: qfont.regular.name; pixelSize: isNxt ? 13 : 10 }
			color: dimmableColors.tileTitleColor
		}
	}

	// ── production bar (right) ──────────────────────────────────────────
	Item {
		id: productionBarArea
		anchors {
			left:   parent.horizontalCenter
			leftMargin: Math.round(parent.width * 0.08)
			right:  parent.right
			rightMargin: Math.round(parent.width * 0.15)
			top:    tileTitle.bottom; topMargin: isNxt ? 10 : 7
			bottom: valueRow.top;     bottomMargin: isNxt ? 6 : 4
		}

		Rectangle {
			id: productionTrack
			anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; bottom: labelP.top; bottomMargin: 3 }
			width: usageTrack.width
			radius: width / 2
			color: dimState ? "#555" : "#ddd"
		}

		Rectangle {
			anchors { left: productionTrack.left; right: productionTrack.right; bottom: productionTrack.bottom }
			height: productionTrack.height * root.productionPct
			radius: productionTrack.radius
			color: root.productionColor
		}

		// animated drops (rise upward — from sun)
		Repeater {
			model: 3
			Rectangle {
				width: productionTrack.width + 2; height: width; radius: width / 2
				color: root.productionColor
				visible: production > 0
				x: productionTrack.x - 1
				NumberAnimation on y {
					from: productionTrack.y + productionTrack.height - height
					to:   productionTrack.y
					duration: 1400
					loops: Animation.Infinite
					running: production > 0
				}
				Component.onCompleted: y = productionTrack.y + productionTrack.height - height - (index / 3.0) * (productionTrack.height - height)
			}
		}

		Text {
			id: labelP
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
			text: "P"
			font { family: qfont.regular.name; pixelSize: isNxt ? 13 : 10 }
			color: dimmableColors.tileTitleColor
		}
	}

	// ── bottom value row ────────────────────────────────────────────────
	Row {
		id: valueRow
		anchors {
			bottom: parent.bottom
			bottomMargin: isNxt ? 12 : 8
			horizontalCenter: parent.horizontalCenter
		}
		spacing: isNxt ? 6 : 4

		Text {
			text: usage + "W"
			font { family: qfont.regular.name; pixelSize: isNxt ? 14 : 11 }
			color: root.usageColor
		}
		Text {
			text: "|"
			font { family: qfont.regular.name; pixelSize: isNxt ? 14 : 11 }
			color: dimmableColors.tileTitleColor
		}
		Text {
			text: production + "W"
			font { family: qfont.regular.name; pixelSize: isNxt ? 14 : 11 }
			color: root.productionColor
		}
	}
}
