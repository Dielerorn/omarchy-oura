import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../Model.js" as Model

// SLEEP tab: sleep summary, stage proportions, hypnogram, nightly HR & HRV curves,
// naps, and all 7 sleep contributors.
Column {
  id: root

  required property var snapshot
  required property var strings
  property int lowScoreThreshold: 70
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property var today: snapshot ? snapshot.today : null
  readonly property var sleep: today ? today.sleep : null
  readonly property var dailySleep: today ? today.dailySleep : null
  readonly property var naps: (today && Array.isArray(today.naps)) ? today.naps : []
  readonly property color dimColor: Qt.darker(foreground, 1.45)
  readonly property int halfW: Math.floor((width - Style.spacing.md) / 2)

  width: parent ? parent.width : Style.space(420)
  spacing: Style.spacing.lg

  // Top summary grid
  Grid {
    width: parent.width
    columns: 2
    columnSpacing: Style.spacing.md
    rowSpacing: Style.spacing.md

    MetricTile {
      width: root.halfW
      label: root.strings.t("sleep.total")
      iconGlyph: Model.GLYPHS.sleep
      value: root.sleep ? Model.fmtDuration(root.sleep.totalSleepDuration) : "—"
      sub: root.sleep
        ? (Model.fmtTimeIso(root.sleep.bedtimeStart) + " → " + Model.fmtTimeIso(root.sleep.bedtimeEnd))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("sleep.scoreEff")
      iconGlyph: Model.GLYPHS.bed
      value: root.dailySleep && root.dailySleep.score !== null
        ? Commons.I18n.formatNumber(root.dailySleep.score, 0) : "—"
      highlightUrgent: !!(root.dailySleep && root.dailySleep.score !== null && root.dailySleep.score < root.lowScoreThreshold)
      sub: root.sleep && root.sleep.efficiency !== null
        ? (root.strings.t("sleep.inBedEff").arg(Model.fmtDuration(root.sleep.timeInBed)).arg(Commons.I18n.formatNumber(root.sleep.efficiency, 0)))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("sleep.lowestAvgHr")
      iconGlyph: Model.GLYPHS.heartPulse
      value: root.sleep && root.sleep.lowestHeartRate !== null
        ? (Commons.I18n.formatNumber(root.sleep.lowestHeartRate, 0) + " bpm") : "—"
      sub: root.sleep && root.sleep.averageHeartRate !== null
        ? root.strings.t("sleep.avgHrFmt").arg(Commons.I18n.formatNumber(root.sleep.averageHeartRate, 1))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("sleep.hrvBreath")
      iconGlyph: Model.GLYPHS.pulse
      value: root.sleep && root.sleep.averageHrv !== null
        ? (Commons.I18n.formatNumber(root.sleep.averageHrv, 0) + " ms") : "—"
      sub: root.sleep && root.sleep.averageBreath !== null
        ? root.strings.t("sleep.breathFmt").arg(Commons.I18n.formatNumber(root.sleep.averageBreath, 1))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }

  // Sleep Stages Stacked Breakdown
  Column {
    width: parent.width
    spacing: Style.spacing.sm
    visible: !!root.sleep

    Row {
      width: parent.width

      PanelSectionHeader {
        text: root.strings.t("sleep.stagesHeader")
        foreground: root.foreground
        fontFamily: root.fontFamily
        width: parent.width - latTxt.implicitWidth - Style.spacing.md
      }

      PlainText {
        id: latTxt
        text: root.sleep
          ? root.strings.t("sleep.latencyFmt").arg(Model.fmtDuration(root.sleep.latency)).arg(Commons.I18n.formatNumber(root.sleep.restlessPeriods, 0))
          : ""
        color: root.dimColor
        font.pixelSize: Style.font.caption
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    StackedBar {
      width: parent.width
      foreground: root.foreground
      fontFamily: root.fontFamily
      segments: root.sleep ? [
        { label: root.strings.t("sleep.deep"),  value: root.sleep.deepSleepDuration,  valueText: Model.fmtDuration(root.sleep.deepSleepDuration),  color: Qt.darker(root.accent, 1.35) },
        { label: root.strings.t("sleep.rem"),   value: root.sleep.remSleepDuration,   valueText: Model.fmtDuration(root.sleep.remSleepDuration),   color: Qt.lighter(root.accent, 1.25) },
        { label: root.strings.t("sleep.light"), value: root.sleep.lightSleepDuration, valueText: Model.fmtDuration(root.sleep.lightSleepDuration), color: Util.alpha(root.accent, 0.72) },
        { label: root.strings.t("sleep.awake"), value: root.sleep.awakeTime,          valueText: Model.fmtDuration(root.sleep.awakeTime),          color: root.urgent }
      ] : []
    }
  }

  // Hypnogram Chart
  HypnogramChart {
    width: parent.width
    title: root.strings.t("sleep.hypnogram")
    startLabel: root.sleep ? Model.fmtTimeIso(root.sleep.bedtimeStart) : ""
    endLabel: root.sleep ? Model.fmtTimeIso(root.sleep.bedtimeEnd) : ""
    phases: root.sleep ? root.sleep.phases5m : []
    foreground: root.foreground
    accent: root.accent
    urgent: root.urgent
    fontFamily: root.fontFamily
  }

  // Nightly Heart Rate & HRV Curves
  LineChart {
    width: parent.width
    title: root.strings.t("sleep.hrCurve")
    values: root.sleep ? root.sleep.hrSeries : []
    unit: "bpm"
    chartHeight: Style.space(66)
    lineColor: root.urgent
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  LineChart {
    width: parent.width
    title: root.strings.t("sleep.hrvCurve")
    values: root.sleep ? root.sleep.hrvSeries : []
    unit: "ms"
    chartHeight: Style.space(66)
    lineColor: root.accent
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  // Naps detected today
  Column {
    visible: root.naps.length > 0
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("sleep.napsHeader")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Repeater {
      model: root.naps
      delegate: BorderSurface {
        required property var modelData
        width: root.width
        implicitHeight: napRow.implicitHeight + Style.spacing.md * 2
        radius: Style.cornerRadius
        color: Style.normalFillFor(root.foreground, root.accent)
        borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

        Row {
          id: napRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Style.spacing.md

          PlainText {
            text: Model.fmtTimeIso(modelData.bedtimeStart) + " – " + Model.fmtTimeIso(modelData.bedtimeEnd)
            color: root.foreground
            font.pixelSize: Style.font.bodySmall
            width: parent.width - napDur.implicitWidth - Style.spacing.md
          }

          PlainText {
            id: napDur
            text: Model.fmtDuration(modelData.totalSleepDuration)
            color: root.accent
            font.bold: true
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }

  // Sleep Contributors
  Column {
    visible: !!(root.dailySleep && root.dailySleep.contributors && Object.keys(root.dailySleep.contributors).length > 0)
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("sleep.contributors")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    ContributorList {
      width: parent.width
      contributors: root.dailySleep ? root.dailySleep.contributors : ({})
      lowThreshold: root.lowScoreThreshold
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }
}
