import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../Model.js" as Model

// VITALS tab: 24h continuous HR graph, Daytime Stress & Resilience,
// Heart Health (CVA, PWV, VO2 Max, SpO2), and Readiness Contributors.
Column {
  id: root

  required property var snapshot
  required property var strings
  property int lowScoreThreshold: 70
  property string tempUnit: "C"
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property var today: snapshot ? snapshot.today : null
  readonly property var hr: today ? today.heartRate : null
  readonly property var stress: today ? today.stress : null
  readonly property var resilience: today ? today.resilience : null
  readonly property var cva: today ? today.cardiovascularAge : null
  readonly property var vo2: today ? today.vo2Max : null
  readonly property var spo2: today ? today.spo2 : null
  readonly property var readiness: today ? today.readiness : null
  readonly property color dimColor: Qt.darker(foreground, 1.45)
  readonly property int halfW: Math.floor((width - Style.spacing.md) / 2)

  readonly property var hrValues: {
    var samples = hr && Array.isArray(hr.samples) ? hr.samples : []
    var out = []
    for (var i = 0; i < samples.length; i++) out.push(samples[i].bpm)
    return out
  }

  width: parent ? parent.width : Style.space(420)
  spacing: Style.spacing.lg

  // 24h Continuous Heart Rate
  LineChart {
    width: parent.width
    title: root.strings.t("vitals.hr24h")
    subtitle: root.hr && root.hr.minBpm !== null
      ? (Commons.I18n.formatNumber(root.hr.minBpm, 0) + "–" + Commons.I18n.formatNumber(root.hr.maxBpm, 0) + " bpm · avg " + Commons.I18n.formatNumber(root.hr.avgBpm, 0))
      : ""
    values: root.hrValues
    unit: "bpm"
    chartHeight: Style.space(76)
    lineColor: root.urgent
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  // Heart Health & Cardio Grid
  PanelSectionHeader {
    text: root.strings.t("vitals.heartHealth")
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Grid {
    width: parent.width
    columns: 2
    columnSpacing: Style.spacing.md
    rowSpacing: Style.spacing.md

    MetricTile {
      width: root.halfW
      label: root.strings.t("vitals.cva")
      iconGlyph: Model.GLYPHS.heartPulse
      value: root.cva && root.cva.vascularAge !== null
        ? root.strings.t("vitals.yearsFmt").arg(Commons.I18n.formatNumber(root.cva.vascularAge, 0))
        : "—"
      sub: {
        if (!root.cva) return ""
        var bits = []
        if (root.cva.deltaFromAge !== null && root.cva.deltaFromAge !== undefined) {
          var d = root.cva.deltaFromAge
          bits.push((d > 0 ? "+" : "") + d + "y vs age")
        }
        if (root.cva.pulseWaveVelocity !== null && root.cva.pulseWaveVelocity !== undefined) {
          bits.push("PWV " + Commons.I18n.formatNumber(root.cva.pulseWaveVelocity, 1) + " m/s")
        }
        return bits.join(" · ")
      }
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("vitals.vo2max")
      iconGlyph: Model.GLYPHS.run
      value: root.vo2 && root.vo2.vo2Max !== null
        ? Commons.I18n.formatNumber(root.vo2.vo2Max, 1) : "—"
      sub: root.vo2 && root.vo2.day ? ("mL/kg/min · " + root.vo2.day) : "mL/kg/min"
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("vital.spo2")
      iconGlyph: Model.GLYPHS.spo2
      value: root.spo2 && root.spo2.average !== null
        ? (Commons.I18n.formatNumber(root.spo2.average, 1) + "%") : "—"
      highlightUrgent: !!(root.spo2 && root.spo2.average !== null && root.spo2.average < 95)
      sub: root.spo2 && root.spo2.breathingDisturbanceIndex !== null
        ? root.strings.t("vital.bdiFmt").arg(Commons.I18n.formatNumber(root.spo2.breathingDisturbanceIndex, 1))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("vital.tempDelta")
      iconGlyph: Model.GLYPHS.temp
      value: root.readiness ? Model.fmtTempDelta(root.readiness.temperatureDeviation, root.tempUnit) : "—"
      highlightUrgent: !!(root.readiness && root.readiness.temperatureDeviation !== null && Math.abs(root.readiness.temperatureDeviation) >= 0.5)
      sub: root.readiness && root.readiness.temperatureTrendDeviation !== null
        ? root.strings.t("vital.trendFmt").arg(Model.fmtTempDelta(root.readiness.temperatureTrendDeviation, root.tempUnit))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }

  // Daytime Stress & Resilience
  Column {
    visible: !!(root.stress || root.resilience)
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("vitals.stressResilience")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    BorderSurface {
      visible: !!root.stress
      width: parent.width
      implicitHeight: stressCol.implicitHeight + Style.spacing.lg * 2
      radius: Style.cornerRadius
      color: Style.normalFillFor(root.foreground, root.accent)
      borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

      Column {
        id: stressCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Style.spacing.lg
        spacing: Style.spacing.sm

        Row {
          width: parent.width

          PlainText {
            text: root.strings.t("vitals.stressDay")
            color: root.foreground
            font.bold: true
            font.pixelSize: Style.font.bodySmall
            width: parent.width - stLbl.implicitWidth - Style.spacing.md
          }

          PlainText {
            id: stLbl
            text: root.stress ? Model.stressShort(root.stress.daySummary) : "—"
            color: (root.stress && String(root.stress.daySummary).toLowerCase() === "stressful") ? root.urgent : root.accent
            font.bold: true
            font.pixelSize: Style.font.bodySmall
          }
        }

        StackedBar {
          width: parent.width
          foreground: root.foreground
          fontFamily: root.fontFamily
          segments: root.stress ? [
            { label: root.strings.t("vitals.restored"), value: root.stress.recoveryHigh, valueText: Model.fmtDuration(root.stress.recoveryHigh), color: root.accent },
            { label: root.strings.t("vitals.stressed"), value: root.stress.stressHigh,   valueText: Model.fmtDuration(root.stress.stressHigh),   color: root.urgent }
          ] : []
        }

        PlainText {
          text: root.strings.t("vitals.stressApiNote")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
          width: parent.width
        }
      }
    }

    // Resilience contributors
    Column {
      visible: !!(root.resilience && root.resilience.contributors && Object.keys(root.resilience.contributors).length > 0)
      width: parent.width
      spacing: Style.spacing.sm

      Row {
        width: parent.width

        PlainText {
          text: root.strings.t("vital.resilience")
          color: root.dimColor
          font.bold: true
          font.pixelSize: Style.font.caption
          width: parent.width - resLvl.implicitWidth - Style.spacing.md
        }

        PlainText {
          id: resLvl
          text: root.resilience ? Model.titleCase(root.resilience.level) : ""
          color: root.accent
          font.bold: true
          font.pixelSize: Style.font.caption
        }
      }

      ContributorList {
        width: parent.width
        contributors: root.resilience ? root.resilience.contributors : ({})
        lowThreshold: root.lowScoreThreshold
        foreground: root.foreground
        accent: root.accent
        urgent: root.urgent
        fontFamily: root.fontFamily
      }
    }
  }

  // Readiness Contributors
  Column {
    visible: !!(root.readiness && root.readiness.contributors && Object.keys(root.readiness.contributors).length > 0)
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("vitals.readinessContributors")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    ContributorList {
      width: parent.width
      contributors: root.readiness ? root.readiness.contributors : ({})
      lowThreshold: root.lowScoreThreshold
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }
}
