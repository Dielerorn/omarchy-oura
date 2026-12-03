import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Smooth, themed Canvas line/area chart for HR, HRV, MET, and 7-day trends.
BorderSurface {
  id: root

  property string title: ""
  property string subtitle: ""
  property var values: []          // array of numbers or nulls
  property string unit: ""
  property real minOverride: NaN
  property real maxOverride: NaN
  property color lineColor: Commons.Color.accent
  property color foreground: Commons.Color.popups.text
  property string fontFamily: Style.font.family
  property int chartHeight: Style.space(76)
  property bool showPoints: false
  property string emptyText: "No data yet"

  readonly property color dimColor: Qt.darker(foreground, 1.45)

  readonly property var stats: {
    var arr = Array.isArray(values) ? values : []
    var mn = Infinity
    var mx = -Infinity
    var sum = 0
    var count = 0
    for (var i = 0; i < arr.length; i++) {
      var v = arr[i]
      if (v === null || v === undefined) continue
      var n = Number(v)
      if (!isFinite(n)) continue
      if (n < mn) mn = n
      if (n > mx) mx = n
      sum += n
      count++
    }
    return {
      count: count,
      min: count > 0 ? mn : 0,
      max: count > 0 ? mx : 0,
      avg: count > 0 ? (sum / count) : 0
    }
  }

  width: parent ? parent.width : Style.space(320)
  implicitHeight: col.implicitHeight + Style.spacing.lg * 2
  radius: Style.cornerRadius
  color: Style.normalFillFor(foreground, lineColor)
  borderSpec: Border.controlSpec("normal", foreground, lineColor)

  onValuesChanged: canvas.requestPaint()
  onLineColorChanged: canvas.requestPaint()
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
      visible: root.title !== "" || root.subtitle !== ""

      PlainText {
        text: root.title
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        width: parent.width - subTxt.implicitWidth - Style.spacing.md
        elide: Text.ElideRight
      }

      PlainText {
        id: subTxt
        text: root.subtitle !== "" ? root.subtitle
          : (root.stats.count > 0
            ? (Commons.I18n.formatNumber(Math.round(root.stats.min), 0) + "–" + Commons.I18n.formatNumber(Math.round(root.stats.max), 0) + (root.unit ? " " + root.unit : ""))
            : "")
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }

    Item {
      width: parent.width
      height: root.chartHeight

      PlainText {
        anchors.centerIn: parent
        visible: root.stats.count < 2
        text: root.emptyText
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Canvas {
        id: canvas
        anchors.fill: parent
        visible: root.stats.count >= 2
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
          var ctx = getContext("2d")
          ctx.clearRect(0, 0, width, height)
          var arr = Array.isArray(root.values) ? root.values : []
          if (arr.length < 2 || width <= 4 || height <= 4) return

          var lo = isFinite(root.minOverride) ? root.minOverride : root.stats.min
          var hi = isFinite(root.maxOverride) ? root.maxOverride : root.stats.max
          if (hi <= lo) { hi = lo + 10; lo = Math.max(0, lo - 10) }
          var pad = (hi - lo) * 0.08
          lo = isFinite(root.minOverride) ? lo : (lo - pad)
          hi = isFinite(root.maxOverride) ? hi : (hi + pad)

          var padX = 4
          var padY = 6
          var plotW = width - padX * 2
          var plotH = height - padY * 2

          // Subtle horizontal reference gridlines
          ctx.strokeStyle = Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.10)
          ctx.lineWidth = 1
          for (var g = 0; g < 3; g++) {
            var gy = Math.round(padY + (plotH * g) / 2) + 0.5
            ctx.beginPath()
            ctx.moveTo(padX, gy)
            ctx.lineTo(width - padX, gy)
            ctx.stroke()
          }

          var pts = []
          for (var i = 0; i < arr.length; i++) {
            var v = arr[i]
            if (v === null || v === undefined || !isFinite(Number(v))) {
              pts.push(null)
              continue
            }
            var x = padX + (arr.length === 1 ? 0 : (i / (arr.length - 1)) * plotW)
            var frac = Math.max(0, Math.min(1, (Number(v) - lo) / (hi - lo)))
            var y = padY + plotH * (1 - frac)
            pts.push({ x: x, y: y })
          }

          // Area fill under contiguous segments
          var fillGrad = ctx.createLinearGradient(0, padY, 0, height - padY)
          fillGrad.addColorStop(0, Qt.rgba(root.lineColor.r, root.lineColor.g, root.lineColor.b, 0.28))
          fillGrad.addColorStop(1, Qt.rgba(root.lineColor.r, root.lineColor.g, root.lineColor.b, 0.02))

          var segStart = -1
          for (var s = 0; s <= pts.length; s++) {
            var p = s < pts.length ? pts[s] : null
            if (p !== null && segStart === -1) {
              segStart = s
            } else if (p === null && segStart !== -1) {
              if (s - segStart >= 2) {
                ctx.beginPath()
                ctx.moveTo(pts[segStart].x, height - padY)
                for (var k = segStart; k < s; k++) ctx.lineTo(pts[k].x, pts[k].y)
                ctx.lineTo(pts[s - 1].x, height - padY)
                ctx.closePath()
                ctx.fillStyle = fillGrad
                ctx.fill()

                ctx.beginPath()
                ctx.moveTo(pts[segStart].x, pts[segStart].y)
                for (var k2 = segStart + 1; k2 < s; k2++) ctx.lineTo(pts[k2].x, pts[k2].y)
                ctx.strokeStyle = root.lineColor
                ctx.lineWidth = 2
                ctx.lineJoin = "round"
                ctx.lineCap = "round"
                ctx.stroke()
              }
              segStart = -1
            }
          }

          if (root.showPoints) {
            ctx.fillStyle = root.lineColor
            for (var m = 0; m < pts.length; m++) {
              if (!pts[m]) continue
              ctx.beginPath()
              ctx.arc(pts[m].x, pts[m].y, 2.8, 0, Math.PI * 2)
              ctx.fill()
            }
          }
        }
      }
    }
  }
}
