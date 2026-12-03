import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Oura-style 4-band Sleep Hypnogram (Awake / REM / Light / Deep) from 5-min epochs.
// Phase codes from Oura API v2: 1 = Deep, 2 = Light, 3 = REM, 4 = Awake.
BorderSurface {
  id: root

  property string title: "Sleep Stages"
  property string startLabel: ""
  property string endLabel: ""
  property var phases: []
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property color dimColor: Qt.darker(foreground, 1.45)
  readonly property color colorAwake: urgent
  readonly property color colorRem: Qt.lighter(accent, 1.25)
  readonly property color colorLight: Util.alpha(accent, 0.72)
  readonly property color colorDeep: Qt.darker(accent, 1.35)

  width: parent ? parent.width : Style.space(320)
  implicitHeight: col.implicitHeight + Style.spacing.lg * 2
  radius: Style.cornerRadius
  color: Style.normalFillFor(foreground, accent)
  borderSpec: Border.controlSpec("normal", foreground, accent)

  onPhasesChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onForegroundChanged: canvas.requestPaint()

  Column {
    id: col
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.margins: Style.spacing.lg
    spacing: Style.spacing.sm

    Row {
      width: parent.width

      PlainText {
        text: root.title
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        width: parent.width - rangeTxt.implicitWidth - Style.spacing.md
        elide: Text.ElideRight
      }

      PlainText {
        id: rangeTxt
        text: (root.startLabel && root.endLabel) ? (root.startLabel + " – " + root.endLabel) : ""
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }

    Item {
      width: parent.width
      height: Style.space(80)

      PlainText {
        anchors.centerIn: parent
        visible: !Array.isArray(root.phases) || root.phases.length < 2
        text: "No sleep stage timeline available"
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Row {
        anchors.fill: parent
        spacing: Style.spacing.sm
        visible: Array.isArray(root.phases) && root.phases.length >= 2

        Column {
          width: Style.space(36)
          height: parent.height

          Repeater {
            model: ["Awake", "REM", "Light", "Deep"]
            delegate: PlainText {
              required property string modelData
              width: parent.width
              height: parent.height / 4
              verticalAlignment: Text.AlignVCenter
              text: modelData
              color: root.dimColor
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
        }

        Canvas {
          id: canvas
          width: Math.max(10, parent.width - Style.space(44))
          height: parent.height
          antialiasing: false
          onWidthChanged: requestPaint()
          onHeightChanged: requestPaint()

          onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var arr = Array.isArray(root.phases) ? root.phases : []
            if (arr.length < 2 || width <= 4 || height <= 4) return

            var bandH = height / 4
            // Subtle band divider lines
            ctx.strokeStyle = Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.08)
            ctx.lineWidth = 1
            for (var r = 1; r < 4; r++) {
              var ry = Math.round(bandH * r) + 0.5
              ctx.beginPath()
              ctx.moveTo(0, ry)
              ctx.lineTo(width, ry)
              ctx.stroke()
            }

            var segW = width / arr.length
            var barPad = Math.max(2, bandH * 0.22)
            var barH = Math.max(3, bandH - barPad * 2)

            for (var i = 0; i < arr.length; i++) {
              var code = Number(arr[i])
              // Row mapping: 4(Awake)=0, 3(REM)=1, 2(Light)=2, 1(Deep)=3
              var row = code === 4 ? 0 : (code === 3 ? 1 : (code === 2 ? 2 : 3))
              var colr = code === 4 ? root.colorAwake
                : (code === 3 ? root.colorRem
                : (code === 2 ? root.colorLight : root.colorDeep))
              ctx.fillStyle = colr
              ctx.fillRect(i * segW, row * bandH + barPad, Math.max(1.2, segW + 0.4), barH)
            }
          }
        }
      }
    }
  }
}
