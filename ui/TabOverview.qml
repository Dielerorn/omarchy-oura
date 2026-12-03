import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../Model.js" as Model

// TODAY tab: 3 hero score cards, alerts/rest mode, key vitals grid, 7d score trend,
// optimal bedtime window, and recent tags.
Column {
  id: root

  required property var snapshot
  required property var strings
  property int lowScoreThreshold: 70
  property string tempUnit: "C"
  property string distanceUnit: "km"
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  signal navigateTab(string tabName)

  readonly property var today: snapshot ? snapshot.today : null
  readonly property var history: snapshot ? snapshot.history : null
  readonly property color dimColor: Qt.darker(foreground, 1.45)

  readonly property var readinessTrend: {
    var arr = history && Array.isArray(history.readiness) ? history.readiness : []
    var out = []
    for (var i = 0; i < arr.length; i++) out.push(arr[i].score)
    return out
  }

  readonly property var sleepTrend: {
    var arr = history && Array.isArray(history.sleep) ? history.sleep : []
    var out = []
    for (var i = 0; i < arr.length; i++) out.push(arr[i].score)
    return out
  }

  readonly property var activityTrend: {
    var arr = history && Array.isArray(history.activity) ? history.activity : []
    var out = []
    for (var i = 0; i < arr.length; i++) out.push(arr[i].score)
    return out
  }

  readonly property int scoreCardW: Math.floor((width - Style.spacing.md * 2) / 3)
  readonly property int halfTileW: Math.floor((width - Style.spacing.md) / 2)

  width: parent ? parent.width : Style.space(420)
  spacing: Style.spacing.lg

  // Rest Mode Banner
  BorderSurface {
    visible: !!(root.today && root.today.restMode && root.today.restMode.active)
    width: parent.width
    implicitHeight: restRow.implicitHeight + Style.spacing.lg * 2
    radius: Style.cornerRadius
    color: Util.alpha(root.accent, 0.14)
    borderSpec: Border.controlSpec("selected", root.foreground, root.accent)

    Row {
      id: restRow
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.spacing.lg
      spacing: Style.spacing.md

      PlainText {
        text: Model.GLYPHS.stress
        color: root.accent
        font.pixelSize: Style.font.heading
        anchors.verticalCenter: parent.verticalCenter
      }

      Column {
        width: parent.width - Style.space(28)
        spacing: Style.spacing.xxs

        PlainText {
          text: root.strings.t("overview.restMode")
          color: root.foreground
          font.bold: true
          font.pixelSize: Style.font.bodySmall
        }

        PlainText {
          text: root.today && root.today.restMode && root.today.restMode.startDay
            ? root.strings.t("overview.restModeSince").arg(root.today.restMode.startDay)
            : root.strings.t("overview.restModeDesc")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
          width: parent.width
        }
      }
    }
  }

  // Local Baseline Deviation Watch (explicitly not official Symptom Radar)
  BorderSurface {
    id: watchCard
    readonly property var watch: root.today ? root.today.baselineWatch : null
    visible: !!(watch && watch.status && watch.status !== "normal")
    width: parent.width
    implicitHeight: watchRow.implicitHeight + Style.spacing.lg * 2
    radius: Style.cornerRadius
    color: Util.alpha(root.urgent, 0.14)
    borderSpec: Border.controlSpec("normal", root.urgent, root.urgent)

    Row {
      id: watchRow
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.spacing.lg
      spacing: Style.spacing.md

      PlainText {
        text: Model.GLYPHS.alert
        color: root.urgent
        font.pixelSize: Style.font.heading
        anchors.verticalCenter: parent.verticalCenter
      }

      Column {
        width: parent.width - Style.space(28)
        spacing: Style.spacing.xxs

        PlainText {
          text: watchCard.watch && watchCard.watch.status === "major"
            ? root.strings.t("overview.strainMajor")
            : root.strings.t("overview.strainMinor")
          color: root.urgent
          font.bold: true
          font.pixelSize: Style.font.bodySmall
        }

        PlainText {
          text: {
            var w = watchCard.watch
            if (!w || !Array.isArray(w.signals)) return ""
            var parts = []
            for (var i = 0; i < w.signals.length; i++) {
              var s = w.signals[i]
              if (s.metric === "temperature") parts.push("Temp " + Model.fmtTempDelta(s.delta, root.tempUnit))
              else if (s.metric === "rhr") parts.push("RHR +" + s.delta + " bpm")
              else if (s.metric === "breath") parts.push("Breath +" + s.delta + "/m")
              else if (s.metric === "hrv") parts.push("HRV " + s.delta + " ms")
            }
            return parts.join(" · ") + " (" + root.strings.t("overview.strainLocalNote") + ")"
          }
          color: root.dimColor
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
          width: parent.width
        }
      }
    }
  }

  // Big 3 Score Cards
  Row {
    width: parent.width
    spacing: Style.spacing.md

    ScoreCard {
      width: root.scoreCardW
      title: root.strings.t("score.readiness")
      iconGlyph: Model.GLYPHS.readiness
      score: root.today && root.today.readiness ? root.today.readiness.score : null
      delta: Model.trendDelta(root.history ? root.history.readiness : [], "score")
      lowThreshold: root.lowScoreThreshold
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
      onClicked: root.navigateTab("VITALS")
    }

    ScoreCard {
      width: root.scoreCardW
      title: root.strings.t("score.sleep")
      iconGlyph: Model.GLYPHS.sleep
      score: root.today && root.today.dailySleep ? root.today.dailySleep.score : null
      delta: Model.trendDelta(root.history ? root.history.sleep : [], "score")
      lowThreshold: root.lowScoreThreshold
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
      onClicked: root.navigateTab("SLEEP")
    }

    ScoreCard {
      width: root.width - root.scoreCardW * 2 - Style.spacing.md * 2
      title: root.strings.t("score.activity")
      iconGlyph: Model.GLYPHS.activity
      score: root.today && root.today.activity ? root.today.activity.score : null
      delta: Model.trendDelta(root.history ? root.history.activity : [], "score")
      lowThreshold: root.lowScoreThreshold
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
      onClicked: root.navigateTab("ACTIVITY")
    }
  }

  // Today's Vitals 2x4 Grid
  PanelSectionHeader {
    text: root.strings.t("overview.vitalsHeader")
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Grid {
    width: parent.width
    columns: 2
    columnSpacing: Style.spacing.md
    rowSpacing: Style.spacing.md

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.sleepTime")
      iconGlyph: Model.GLYPHS.bed
      value: root.today && root.today.sleep ? Model.fmtDuration(root.today.sleep.totalSleepDuration) : "—"
      sub: root.today && root.today.sleep && root.today.sleep.efficiency !== null
        ? root.strings.t("vital.efficiencyFmt").arg(Commons.I18n.formatNumber(root.today.sleep.efficiency, 0))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.hrvRhr")
      iconGlyph: Model.GLYPHS.pulse
      value: (root.today && root.today.sleep && root.today.sleep.averageHrv !== null
        ? (Commons.I18n.formatNumber(root.today.sleep.averageHrv, 0) + " ms") : "—")
      sub: root.today && root.today.sleep && root.today.sleep.lowestHeartRate !== null
        ? root.strings.t("vital.rhrFmt").arg(Commons.I18n.formatNumber(root.today.sleep.lowestHeartRate, 0))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.steps")
      iconGlyph: Model.GLYPHS.steps
      value: root.today && root.today.activity
        ? Commons.I18n.formatNumber(root.today.activity.steps, 0) : "—"
      sub: root.today && root.today.activity
        ? (Commons.I18n.formatNumber(root.today.activity.activeCalories, 0) + " kcal · " + Model.fmtDistance(root.today.activity.equivalentWalkingDistance, root.distanceUnit))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.heartRate")
      iconGlyph: Model.GLYPHS.heart
      value: root.today && root.today.heartRate && root.today.heartRate.latestBpm !== null
        ? (Commons.I18n.formatNumber(root.today.heartRate.latestBpm, 0) + " bpm") : "—"
      sub: root.today && root.today.heartRate && root.today.heartRate.latestTimestamp
        ? (Model.titleCase(root.today.heartRate.latestSource) + " · " + Model.fmtTimeIso(root.today.heartRate.latestTimestamp))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.tempDelta")
      iconGlyph: Model.GLYPHS.temp
      value: root.today && root.today.readiness
        ? Model.fmtTempDelta(root.today.readiness.temperatureDeviation, root.tempUnit) : "—"
      highlightUrgent: !!(root.today && root.today.readiness && root.today.readiness.temperatureDeviation !== null && Math.abs(root.today.readiness.temperatureDeviation) >= 0.5)
      sub: root.today && root.today.readiness && root.today.readiness.temperatureTrendDeviation !== null
        ? root.strings.t("vital.trendFmt").arg(Model.fmtTempDelta(root.today.readiness.temperatureTrendDeviation, root.tempUnit))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.spo2")
      iconGlyph: Model.GLYPHS.spo2
      value: root.today && root.today.spo2 && root.today.spo2.average !== null
        ? (Commons.I18n.formatNumber(root.today.spo2.average, 1) + "%") : "—"
      highlightUrgent: !!(root.today && root.today.spo2 && root.today.spo2.average !== null && root.today.spo2.average < 95)
      sub: root.today && root.today.spo2 && root.today.spo2.breathingDisturbanceIndex !== null
        ? root.strings.t("vital.bdiFmt").arg(Commons.I18n.formatNumber(root.today.spo2.breathingDisturbanceIndex, 1))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.daytimeStress")
      iconGlyph: Model.GLYPHS.stress
      value: root.today && root.today.stress
        ? Model.stressShort(root.today.stress.daySummary) : "—"
      highlightUrgent: !!(root.today && root.today.stress && String(root.today.stress.daySummary).toLowerCase() === "stressful")
      sub: root.today && root.today.stress
        ? (root.strings.t("vital.stressSub").arg(Model.fmtDuration(root.today.stress.stressHigh)).arg(Model.fmtDuration(root.today.stress.recoveryHigh)))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfTileW
      label: root.strings.t("vital.resilience")
      iconGlyph: Model.GLYPHS.resilience
      value: root.today && root.today.resilience && root.today.resilience.level
        ? Model.titleCase(root.today.resilience.level) : "—"
      sub: root.today && root.today.cardiovascularAge && root.today.cardiovascularAge.vascularAge !== null
        ? root.strings.t("vital.cvaShortFmt").arg(Commons.I18n.formatNumber(root.today.cardiovascularAge.vascularAge, 0))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }

  // 7-Day Readiness Trend Chart
  LineChart {
    width: parent.width
    title: root.strings.t("overview.readiness7d")
    values: root.readinessTrend
    minOverride: 40
    maxOverride: 100
    showPoints: true
    chartHeight: Style.space(64)
    lineColor: root.accent
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  // Optimal Bedtime Window
  BorderSurface {
    id: bedtimeCard
    readonly property var bw: root.today ? root.today.bedtimeWindow : null
    visible: !!(bw && bw.startOffsetSec !== null && bw.endOffsetSec !== null)
    width: parent.width
    implicitHeight: bedRow.implicitHeight + Style.spacing.lg * 2
    radius: Style.cornerRadius
    color: Style.normalFillFor(root.foreground, root.accent)
    borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

    Row {
      id: bedRow
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.spacing.lg
      spacing: Style.spacing.md

      PlainText {
        text: Model.GLYPHS.clock
        color: root.accent
        font.pixelSize: Style.font.heading
        anchors.verticalCenter: parent.verticalCenter
      }

      Column {
        width: parent.width - Style.space(28)
        spacing: Style.spacing.xxs

        PlainText {
          text: root.strings.t("overview.bedtimeWindow")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        PlainText {
          text: bedtimeCard.bw
            ? (Model.fmtBedtimeOffset(bedtimeCard.bw.startOffsetSec) + " – " + Model.fmtBedtimeOffset(bedtimeCard.bw.endOffsetSec))
            : ""
          color: root.foreground
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
      }
    }
  }

  // Recent Tags
  Column {
    visible: !!(root.snapshot && Array.isArray(root.snapshot.tags) && root.snapshot.tags.length > 0)
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("overview.recentTags")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Flow {
      width: parent.width
      spacing: Style.spacing.sm

      Repeater {
        model: root.snapshot && Array.isArray(root.snapshot.tags) ? root.snapshot.tags.slice(0, 8) : []

        delegate: BorderSurface {
          required property var modelData
          radius: Style.cornerRadius
          color: Style.normalFillFor(root.foreground, root.accent)
          borderSpec: Border.controlSpec("normal", root.foreground, root.accent)
          implicitWidth: tagRow.implicitWidth + Style.spacing.lg * 2
          implicitHeight: tagRow.implicitHeight + Style.spacing.sm * 2

          Row {
            id: tagRow
            anchors.centerIn: parent
            spacing: Style.spacing.xs

            PlainText {
              text: Model.GLYPHS.tag
              color: root.accent
              font.pixelSize: Style.font.caption
              anchors.verticalCenter: parent.verticalCenter
            }

            PlainText {
              text: Model.titleCase(modelData.label) + (modelData.comment ? " · " + modelData.comment : "")
              color: root.foreground
              font.pixelSize: Style.font.caption
              maximumLineCount: 1
              elide: Text.ElideRight
              width: Math.min(implicitWidth, root.width - Style.space(48))
            }
          }
        }
      }
    }
  }
}
