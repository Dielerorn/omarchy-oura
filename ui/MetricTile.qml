import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Compact stat tile for secondary metrics (RHR, HRV, SpO2, Temp, Steps, VO2, etc.).
BorderSurface {
  id: root

  property string label: ""
  property string value: "—"
  property string sub: ""
  property string iconGlyph: ""
  property bool highlightUrgent: false
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property color dimColor: Qt.darker(foreground, 1.45)

  radius: Style.cornerRadius
  color: Style.normalFillFor(foreground, accent)
  borderSpec: Border.controlSpec("normal", foreground, accent)
  implicitHeight: col.implicitHeight + Style.spacing.lg * 2

  Column {
    id: col
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.margins: Style.spacing.lg
    spacing: Style.spacing.xxs

    Row {
      width: parent.width
      spacing: Style.spacing.xs

      PlainText {
        visible: root.iconGlyph !== ""
        text: root.iconGlyph
        color: root.highlightUrgent ? root.urgent : root.accent
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        anchors.verticalCenter: parent.verticalCenter
      }

      PlainText {
        text: root.label.toUpperCase()
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 0.6
        elide: Text.ElideRight
        width: Math.max(0, parent.width - (root.iconGlyph !== "" ? Style.space(16) : 0))
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    PlainText {
      text: root.value
      color: root.highlightUrgent ? root.urgent : root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.heading
      font.bold: true
      width: parent.width
      elide: Text.ElideRight
    }

    PlainText {
      visible: root.sub !== ""
      text: root.sub
      color: root.dimColor
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      width: parent.width
      elide: Text.ElideRight
    }
  }
}
