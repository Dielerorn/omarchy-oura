import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Compact score tile for Readiness, Sleep, and Activity on the Today tab.
BorderSurface {
  id: root

  property string title: ""
  property string iconGlyph: ""
  property var score: null
  property var delta: null
  property int lowThreshold: 70
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  signal clicked()

  readonly property bool hasScore: score !== null && score !== undefined && isFinite(score)
  readonly property bool isLow: hasScore && Number(score) < lowThreshold
  readonly property color barColor: isLow ? urgent : accent
  readonly property color dimColor: Qt.darker(foreground, 1.45)

  radius: Style.cornerRadius
  color: mouse.containsMouse ? Style.hoverFillFor(foreground, accent) : Style.normalFillFor(foreground, accent)
  borderSpec: Border.controlSpec(mouse.containsMouse ? "hover-cursor" : "normal", foreground, accent)
  implicitHeight: contentCol.implicitHeight + Style.spacing.xl * 2

  Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }

  Column {
    id: contentCol
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.margins: Style.spacing.xl
    spacing: Style.spacing.sm

    Row {
      width: parent.width
      spacing: Style.spacing.xs

      PlainText {
        text: root.iconGlyph
        color: root.barColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter
      }

      PlainText {
        text: root.title.toUpperCase()
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 0.8
        elide: Text.ElideRight
        width: Math.max(0, parent.width - Style.space(18))
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Row {
      width: parent.width
      spacing: Style.spacing.sm

      PlainText {
        text: root.hasScore ? Commons.I18n.formatNumber(Math.round(Number(root.score)), 0) : "—"
        color: root.isLow ? root.urgent : root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.display
        font.bold: true
      }

      PlainText {
        visible: root.delta !== null && root.delta !== undefined && isFinite(root.delta)
        text: {
          if (!visible) return ""
          var d = Math.round(Number(root.delta))
          return (d > 0 ? "+" : "") + Commons.I18n.formatNumber(d, 0)
        }
        color: {
          if (!visible) return root.dimColor
          var d = Number(root.delta)
          return d < -3 ? root.urgent : (d > 0 ? root.accent : root.dimColor)
        }
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        anchors.baseline: parent.children[0].baseline
      }
    }

    Rectangle {
      width: parent.width
      height: Style.space(4)
      radius: height / 2
      color: Util.alpha(root.foreground, 0.14)

      Rectangle {
        width: root.hasScore ? Math.max(0, Math.min(1, Number(root.score) / 100.0)) * parent.width : 0
        height: parent.height
        radius: parent.radius
        color: root.barColor

        Behavior on width {
          NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
        }
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
