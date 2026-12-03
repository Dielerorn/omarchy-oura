import QtQuick
import qs.Commons
import qs.Commons as Commons

// Multi-segment horizontal proportion bar with legend (Sleep stages, Activity mix, Stress/Recovery).
Column {
  id: root

  // Each item: { label: string, value: number, valueText: string, color: color }
  property var segments: []
  property color foreground: Commons.Color.popups.text
  property string fontFamily: Style.font.family

  readonly property color dimColor: Qt.darker(foreground, 1.45)

  readonly property real total: {
    var sum = 0
    var list = Array.isArray(segments) ? segments : []
    for (var i = 0; i < list.length; i++) {
      var v = Number(list[i].value)
      if (isFinite(v) && v > 0) sum += v
    }
    return sum
  }

  width: parent ? parent.width : Style.space(320)
  spacing: Style.spacing.sm

  Rectangle {
    width: parent.width
    height: Style.space(8)
    radius: height / 2
    color: Util.alpha(root.foreground, 0.12)
    clip: true

    Row {
      anchors.fill: parent
      Repeater {
        model: root.segments
        delegate: Rectangle {
          required property var modelData
          height: parent.height
          width: root.total > 0 && Number(modelData.value) > 0
            ? (Number(modelData.value) / root.total) * parent.width : 0
          color: modelData.color
        }
      }
    }
  }

  Flow {
    width: parent.width
    spacing: Style.spacing.lg

    Repeater {
      model: root.segments
      delegate: Row {
        required property var modelData
        spacing: Style.spacing.xs

        Rectangle {
          width: Style.space(7)
          height: Style.space(7)
          radius: width / 2
          color: modelData.color
          anchors.verticalCenter: parent.verticalCenter
        }

        PlainText {
          text: modelData.label + " " + modelData.valueText
          color: root.dimColor
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
