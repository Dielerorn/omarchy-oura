import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../Model.js" as Model

// Displays Oura contributor dictionaries (0..100) as compact labeled meters.
Column {
  id: root

  property var contributors: ({})
  property int lowThreshold: 70
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property color dimColor: Qt.darker(foreground, 1.45)

  readonly property var rows: {
    var src = contributors || {}
    var list = []
    var keys = Object.keys(src).sort()
    for (var i = 0; i < keys.length; i++) {
      var k = keys[i]
      var v = Number(src[k])
      if (isFinite(v)) {
        list.push({
          key: k,
          label: Model.titleCase(k),
          value: Math.max(0, Math.min(100, Math.round(v)))
        })
      }
    }
    return list
  }

  width: parent ? parent.width : Style.space(300)
  spacing: Style.spacing.sm

  Repeater {
    model: root.rows

    delegate: Column {
      required property var modelData
      width: root.width
      spacing: Style.spacing.xxs

      Row {
        width: parent.width

        PlainText {
          text: modelData.label
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          width: parent.width - valLabel.implicitWidth - Style.spacing.md
          elide: Text.ElideRight
        }

        PlainText {
          id: valLabel
          text: Commons.I18n.formatNumber(modelData.value, 0)
          color: modelData.value < root.lowThreshold ? root.urgent : root.dimColor
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }
      }

      Rectangle {
        width: parent.width
        height: Style.space(4)
        radius: height / 2
        color: Util.alpha(root.foreground, 0.12)

        Rectangle {
          width: (modelData.value / 100.0) * parent.width
          height: parent.height
          radius: parent.radius
          color: modelData.value < root.lowThreshold ? root.urgent : root.accent
        }
      }
    }
  }
}
