import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../Model.js" as Model

// ACTIVITY tab: goal progress, steps/calories/distance, movement breakdown,
// MET intensity curve, contributors, and recent workouts & sessions.
Column {
  id: root

  required property var snapshot
  required property var strings
  property int lowScoreThreshold: 70
  property string distanceUnit: "km"
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property var today: snapshot ? snapshot.today : null
  readonly property var act: today ? today.activity : null
  readonly property var workouts: (snapshot && Array.isArray(snapshot.workouts)) ? snapshot.workouts : []
  readonly property var sessions: (snapshot && Array.isArray(snapshot.sessions)) ? snapshot.sessions : []
  readonly property color dimColor: Qt.darker(foreground, 1.45)
  readonly property int halfW: Math.floor((width - Style.spacing.md) / 2)

  readonly property real goalFrac: {
    if (!act || !act.targetCalories || act.targetCalories <= 0) return 0
    return Math.max(0, Math.min(1, act.activeCalories / act.targetCalories))
  }

  width: parent ? parent.width : Style.space(420)
  spacing: Style.spacing.lg

  // Daily Active Calorie Goal Progress Card
  BorderSurface {
    visible: !!root.act
    width: parent.width
    implicitHeight: goalCol.implicitHeight + Style.spacing.lg * 2
    radius: Style.cornerRadius
    color: Style.normalFillFor(root.foreground, root.accent)
    borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

    Column {
      id: goalCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.spacing.lg
      spacing: Style.spacing.sm

      Row {
        width: parent.width

        PlainText {
          text: root.strings.t("activity.dailyGoal")
          color: root.foreground
          font.bold: true
          font.pixelSize: Style.font.bodySmall
          width: parent.width - goalVal.implicitWidth - Style.spacing.md
        }

        PlainText {
          id: goalVal
          text: root.act
            ? (Commons.I18n.formatNumber(root.act.activeCalories, 0) + " / " + Commons.I18n.formatNumber(root.act.targetCalories, 0) + " kcal")
            : ""
          color: root.accent
          font.bold: true
          font.pixelSize: Style.font.bodySmall
        }
      }

      Rectangle {
        width: parent.width
        height: Style.space(6)
        radius: height / 2
        color: Util.alpha(root.foreground, 0.14)

        Rectangle {
          width: root.goalFrac * parent.width
          height: parent.height
          radius: parent.radius
          color: root.accent
        }
      }

      PlainText {
        text: root.act
          ? (root.act.metersToTarget > 0
            ? root.strings.t("activity.remainingFmt").arg(Model.fmtDistance(root.act.metersToTarget, root.distanceUnit))
            : root.strings.t("activity.goalReached"))
          : ""
        color: root.dimColor
        font.pixelSize: Style.font.caption
      }
    }
  }

  // Activity Stat Grid
  Grid {
    width: parent.width
    columns: 2
    columnSpacing: Style.spacing.md
    rowSpacing: Style.spacing.md

    MetricTile {
      width: root.halfW
      label: root.strings.t("activity.steps")
      iconGlyph: Model.GLYPHS.steps
      value: root.act ? Commons.I18n.formatNumber(root.act.steps, 0) : "—"
      sub: root.act ? Model.fmtDistance(root.act.equivalentWalkingDistance, root.distanceUnit) : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("activity.totalBurn")
      iconGlyph: Model.GLYPHS.activity
      value: root.act ? (Commons.I18n.formatNumber(root.act.totalCalories, 0) + " kcal") : "—"
      sub: root.act ? root.strings.t("activity.inactivityFmt").arg(Commons.I18n.formatNumber(root.act.inactivityAlerts, 0)) : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }

  // Movement Time Breakdown
  Column {
    visible: !!root.act
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("activity.breakdown")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    StackedBar {
      width: parent.width
      foreground: root.foreground
      fontFamily: root.fontFamily
      segments: root.act ? [
        { label: root.strings.t("activity.high"),      value: root.act.highActivityTime,   valueText: Model.fmtDuration(root.act.highActivityTime),   color: root.urgent },
        { label: root.strings.t("activity.med"),       value: root.act.mediumActivityTime, valueText: Model.fmtDuration(root.act.mediumActivityTime), color: root.accent },
        { label: root.strings.t("activity.low"),       value: root.act.lowActivityTime,    valueText: Model.fmtDuration(root.act.lowActivityTime),    color: Util.alpha(root.accent, 0.58) },
        { label: root.strings.t("activity.sedentary"), value: root.act.sedentaryTime,      valueText: Model.fmtDuration(root.act.sedentaryTime),      color: Util.alpha(root.foreground, 0.30) }
      ] : []
    }
  }

  // MET Intensity Timeline
  LineChart {
    width: parent.width
    title: root.strings.t("activity.metCurve")
    values: root.act ? root.act.metSeries : []
    unit: "MET"
    minOverride: 0.8
    chartHeight: Style.space(66)
    lineColor: root.accent
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  // Workouts & Mindfulness Sessions
  Column {
    visible: root.workouts.length > 0
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("activity.workouts")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Repeater {
      model: root.workouts.slice(0, 6)
      delegate: BorderSurface {
        required property var modelData
        width: root.width
        implicitHeight: wRow.implicitHeight + Style.spacing.md * 2
        radius: Style.cornerRadius
        color: Style.normalFillFor(root.foreground, root.accent)
        borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

        Row {
          id: wRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Style.spacing.md
          spacing: Style.spacing.md

          PlainText {
            text: Model.GLYPHS.run
            color: root.accent
            font.pixelSize: Style.font.title
            anchors.verticalCenter: parent.verticalCenter
          }

          Column {
            width: parent.width - Style.space(26) - wRight.implicitWidth - Style.spacing.md
            spacing: Style.spacing.xxs

            PlainText {
              text: modelData.label !== "" ? modelData.label : Model.titleCase(modelData.activity)
              color: root.foreground
              font.bold: true
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
              width: parent.width
            }

            PlainText {
              text: {
                var bits = [modelData.day]
                if (modelData.durationSec > 0) bits.push(Model.fmtDuration(modelData.durationSec))
                if (modelData.distance && modelData.distance > 0) bits.push(Model.fmtDistance(modelData.distance, root.distanceUnit))
                if (modelData.intensity) bits.push(Model.titleCase(modelData.intensity))
                return bits.join(" · ")
              }
              color: root.dimColor
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
              width: parent.width
            }
          }

          PlainText {
            id: wRight
            text: modelData.calories !== null && modelData.calories !== undefined
              ? (Commons.I18n.formatNumber(modelData.calories, 0) + " kcal") : ""
            color: root.accent
            font.bold: true
            font.pixelSize: Style.font.bodySmall
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }
    }
  }

  Column {
    visible: root.sessions.length > 0
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("activity.sessions")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Repeater {
      model: root.sessions.slice(0, 4)
      delegate: BorderSurface {
        required property var modelData
        width: root.width
        implicitHeight: sRow.implicitHeight + Style.spacing.md * 2
        radius: Style.cornerRadius
        color: Style.normalFillFor(root.foreground, root.accent)
        borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

        Row {
          id: sRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Style.spacing.md

          PlainText {
            text: Model.GLYPHS.stress + "  " + Model.titleCase(modelData.type) + " · " + modelData.day
            color: root.foreground
            font.pixelSize: Style.font.bodySmall
            width: parent.width - sDur.implicitWidth - Style.spacing.md
            elide: Text.ElideRight
          }

          PlainText {
            id: sDur
            text: Model.fmtDuration(modelData.durationSec)
            color: root.dimColor
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
      }
    }
  }

  // Activity Contributors
  Column {
    visible: !!(root.act && root.act.contributors && Object.keys(root.act.contributors).length > 0)
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("activity.contributors")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    ContributorList {
      width: parent.width
      contributors: root.act ? root.act.contributors : ({})
      lowThreshold: root.lowScoreThreshold
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }
}
