import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../Model.js" as Model

// BAR & SETTINGS tab: live bar preview, one-click presets, toggle + reorder every
// bar metric, display style/separator/thresholds, sync disclosure, and units.
Column {
  id: root

  required property var strings
  required property var barMetrics
  required property var barPreviewSegments
  property bool showIcon: true
  property string barStyle: "icons"
  property string barSeparator: "space"
  property bool colorUrgentScores: true
  property int lowScoreThreshold: 70
  property int lowBatteryThreshold: 20
  property bool lowBatteryNotify: true
  property bool autoSync: true
  property int refreshIntervalMin: 20
  property string tempUnit: "C"
  property string distanceUnit: "km"
  property int panelWidth: 450
  property bool demoMode: false

  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  signal updateSetting(string key, var value)
  signal applyPreset(var metrics, bool showIconVal)
  signal toggleMetric(string key)
  signal moveMetric(string key, int delta)

  readonly property color dimColor: Qt.darker(foreground, 1.45)
  readonly property var metricRows: Model.orderedMetricRows(barMetrics)
  readonly property string sepText: Model.separatorString(barSeparator)

  width: parent ? parent.width : Style.space(420)
  spacing: Style.spacing.lg

  // Live Bar Preview
  BorderSurface {
    width: parent.width
    implicitHeight: previewCol.implicitHeight + Style.spacing.lg * 2
    radius: Style.cornerRadius
    color: Style.normalFillFor(root.foreground, root.accent)
    borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

    Column {
      id: previewCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.spacing.lg
      spacing: Style.spacing.sm

      PlainText {
        text: root.strings.t("settings.barPreview").toUpperCase()
        color: root.dimColor
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 0.8
      }

      BorderSurface {
        width: parent.width
        implicitHeight: Style.space(30)
        radius: Style.cornerRadius
        color: Commons.Color.bar.background
        borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

        Row {
          anchors.centerIn: parent
          spacing: 0

          PlainText {
            visible: root.showIcon || root.barPreviewSegments.length === 0
            text: Model.GLYPHS.ring + (root.barPreviewSegments.length > 0 ? "  " : "")
            color: root.accent
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
            anchors.verticalCenter: parent.verticalCenter
          }

          Repeater {
            model: root.barPreviewSegments
            delegate: Row {
              required property var modelData
              required property int index

              PlainText {
                visible: index > 0
                text: root.sepText
                color: root.dimColor
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                anchors.verticalCenter: parent.verticalCenter
              }

              PlainText {
                text: modelData.text
                color: modelData.urgent ? root.urgent : Commons.Color.bar.text
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                anchors.verticalCenter: parent.verticalCenter
              }
            }
          }
        }
      }
    }
  }

  // One-click Bar Presets
  Column {
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("settings.presets")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Flow {
      width: parent.width
      spacing: Style.spacing.sm

      Repeater {
        model: Model.BAR_PRESETS
        delegate: Button {
          required property var modelData
          text: root.strings.t(modelData.labelKey)
          bordered: true
          selected: JSON.stringify(Model.normalizeBarMetrics(root.barMetrics)) === JSON.stringify(modelData.metrics)
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          fontSize: Style.font.bodySmall
          onClicked: root.applyPreset(modelData.metrics, modelData.showIcon)
        }
      }
    }
  }

  // Bar Metrics Picker + Order Controls
  Column {
    width: parent.width
    spacing: Style.spacing.sm

    PanelSectionHeader {
      text: root.strings.t("settings.barMetricsHeader")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    PlainText {
      text: root.strings.t("settings.barMetricsHint")
      color: root.dimColor
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      width: parent.width
    }

    Repeater {
      model: root.metricRows
      delegate: BorderSurface {
        required property var modelData
        width: root.width
        implicitHeight: Math.max(Style.space(38), mRow.implicitHeight + Style.spacing.md * 2)
        radius: Style.cornerRadius
        color: modelData.enabled
          ? Style.hoverFillFor(root.foreground, root.accent)
          : Style.normalFillFor(root.foreground, root.accent)
        borderSpec: Border.controlSpec(modelData.enabled ? "hover-cursor" : "normal", root.foreground, root.accent)

        Row {
          id: mRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: Style.spacing.lg
          anchors.rightMargin: Style.spacing.md
          spacing: Style.spacing.md

          PlainText {
            text: modelData.meta.icon
            color: modelData.enabled ? root.accent : root.dimColor
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            width: Style.space(18)
            horizontalAlignment: Text.AlignHCenter
            anchors.verticalCenter: parent.verticalCenter
          }

          Item {
            width: Math.max(40, parent.width - Style.space(18) - controlsRow.implicitWidth - Style.spacing.md * 2)
            height: labelCol.implicitHeight
            anchors.verticalCenter: parent.verticalCenter

            Column {
              id: labelCol
              width: parent.width
              spacing: 1

              PlainText {
                text: root.strings.t(modelData.meta.nameKey)
                color: root.foreground
                font.bold: modelData.enabled
                font.pixelSize: Style.font.bodySmall
                elide: Text.ElideRight
                width: parent.width
              }

              PlainText {
                text: root.strings.t(modelData.meta.descKey)
                color: root.dimColor
                font.pixelSize: Style.font.caption
                elide: Text.ElideRight
                width: parent.width
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.toggleMetric(modelData.meta.key)
            }
          }

          Row {
            id: controlsRow
            spacing: Style.spacing.xs
            anchors.verticalCenter: parent.verticalCenter

            PanelActionButton {
              visible: modelData.enabled && modelData.enabledCount > 1
              enabled: modelData.orderIndex > 0
              iconText: Model.GLYPHS.up
              tooltipText: root.strings.t("settings.moveEarlier")
              foreground: root.foreground
              fontFamily: root.fontFamily
              onClicked: root.moveMetric(modelData.meta.key, -1)
            }

            PanelActionButton {
              visible: modelData.enabled && modelData.enabledCount > 1
              enabled: modelData.orderIndex < modelData.enabledCount - 1
              iconText: Model.GLYPHS.down
              tooltipText: root.strings.t("settings.moveLater")
              foreground: root.foreground
              fontFamily: root.fontFamily
              onClicked: root.moveMetric(modelData.meta.key, 1)
            }

            ToggleSwitch {
              checked: modelData.enabled
              foreground: root.foreground
              accent: root.accent
              anchors.verticalCenter: parent.verticalCenter
              onToggled: root.toggleMetric(modelData.meta.key)
            }
          }
        }
      }
    }
  }

  PanelSeparator { foreground: root.foreground }

  // Bar Formatting
  PanelSectionHeader {
    text: root.strings.t("settings.barAppearance")
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Toggle {
    width: parent.width
    label: root.strings.t("settings.showIcon")
    description: root.strings.t("settings.showIconDesc")
    checked: root.showIcon
    foreground: root.foreground
    accent: root.accent
    fontFamily: root.fontFamily
    onClicked: root.updateSetting("showIcon", !root.showIcon)
  }

  Column {
    width: parent.width
    spacing: Style.spacing.xs

    PlainText {
      text: root.strings.t("settings.barStyle")
      color: root.dimColor
      font.pixelSize: Style.font.caption
      font.bold: true
    }

    ButtonGroup {
      value: root.barStyle
      focusable: false
      foreground: root.foreground
      accent: root.accent
      fontFamily: root.fontFamily
      options: [
        { value: "icons",   label: root.strings.t("settings.styleIcons") },
        { value: "compact", label: root.strings.t("settings.styleCompact") },
        { value: "labeled", label: root.strings.t("settings.styleLabeled") }
      ]
      onChanged: function(v) { root.updateSetting("barStyle", v) }
    }
  }

  Column {
    width: parent.width
    spacing: Style.spacing.xs

    PlainText {
      text: root.strings.t("settings.barSeparator")
      color: root.dimColor
      font.pixelSize: Style.font.caption
      font.bold: true
    }

    ButtonGroup {
      value: root.barSeparator
      focusable: false
      foreground: root.foreground
      accent: root.accent
      fontFamily: root.fontFamily
      options: [
        { value: "space", label: root.strings.t("settings.sepSpace") },
        { value: "dot",   label: root.strings.t("settings.sepDot") },
        { value: "pipe",  label: root.strings.t("settings.sepPipe") }
      ]
      onChanged: function(v) { root.updateSetting("barSeparator", v) }
    }
  }

  Toggle {
    width: parent.width
    label: root.strings.t("settings.colorUrgent")
    description: root.strings.t("settings.colorUrgentDesc")
    checked: root.colorUrgentScores
    foreground: root.foreground
    accent: root.accent
    fontFamily: root.fontFamily
    onClicked: root.updateSetting("colorUrgentScores", !root.colorUrgentScores)
  }

  // Threshold Steppers Row
  Row {
    width: parent.width
    spacing: Style.spacing.md

    BorderSurface {
      width: Math.floor((parent.width - Style.spacing.md) / 2)
      implicitHeight: scoreStepCol.implicitHeight + Style.spacing.md * 2
      radius: Style.cornerRadius
      color: Style.normalFillFor(root.foreground, root.accent)
      borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

      Column {
        id: scoreStepCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Style.spacing.md
        spacing: Style.spacing.xs

        PlainText {
          text: root.strings.t("settings.lowScoreAt")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        Row {
          spacing: Style.spacing.sm

          Button {
            text: "−"
            bordered: true
            foreground: root.foreground
            accent: root.accent
            onClicked: root.updateSetting("lowScoreThreshold", Math.max(40, root.lowScoreThreshold - 5))
          }

          PlainText {
            text: Commons.I18n.formatNumber(root.lowScoreThreshold, 0)
            color: root.foreground
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
          }

          Button {
            text: "+"
            bordered: true
            foreground: root.foreground
            accent: root.accent
            onClicked: root.updateSetting("lowScoreThreshold", Math.min(85, root.lowScoreThreshold + 5))
          }
        }
      }
    }

    BorderSurface {
      width: parent.width - Math.floor((parent.width - Style.spacing.md) / 2) - Style.spacing.md
      implicitHeight: batStepCol.implicitHeight + Style.spacing.md * 2
      radius: Style.cornerRadius
      color: Style.normalFillFor(root.foreground, root.accent)
      borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

      Column {
        id: batStepCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Style.spacing.md
        spacing: Style.spacing.xs

        PlainText {
          text: root.strings.t("settings.lowBatteryAt")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        Row {
          spacing: Style.spacing.sm

          Button {
            text: "−"
            bordered: true
            foreground: root.foreground
            accent: root.accent
            onClicked: root.updateSetting("lowBatteryThreshold", Math.max(5, root.lowBatteryThreshold - 5))
          }

          PlainText {
            text: Commons.I18n.formatNumber(root.lowBatteryThreshold, 0) + "%"
            color: root.foreground
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
          }

          Button {
            text: "+"
            bordered: true
            foreground: root.foreground
            accent: root.accent
            onClicked: root.updateSetting("lowBatteryThreshold", Math.min(50, root.lowBatteryThreshold + 5))
          }
        }
      }
    }
  }

  PanelSeparator { foreground: root.foreground }

  // Sync, Alerts & Units
  PanelSectionHeader {
    text: root.strings.t("settings.syncAndUnits")
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Toggle {
    width: parent.width
    label: root.strings.t("settings.autoSync")
    description: root.strings.t("settings.autoSyncDesc")
    checked: root.autoSync
    foreground: root.foreground
    accent: root.accent
    fontFamily: root.fontFamily
    onClicked: root.updateSetting("autoSync", !root.autoSync)
  }

  Column {
    visible: root.autoSync
    width: parent.width
    spacing: Style.spacing.xs

    PlainText {
      text: root.strings.t("settings.syncInterval")
      color: root.dimColor
      font.pixelSize: Style.font.caption
      font.bold: true
    }

    ButtonGroup {
      value: String(root.refreshIntervalMin)
      focusable: false
      foreground: root.foreground
      accent: root.accent
      fontFamily: root.fontFamily
      options: [
        { value: "10", label: "10m" },
        { value: "15", label: "15m" },
        { value: "20", label: "20m" },
        { value: "30", label: "30m" },
        { value: "60", label: "60m" }
      ]
      onChanged: function(v) { root.updateSetting("refreshIntervalMin", parseInt(v, 10) || 20) }
    }
  }

  Toggle {
    width: parent.width
    label: root.strings.t("settings.lowBatNotify")
    description: root.strings.t("settings.lowBatNotifyDesc")
    checked: root.lowBatteryNotify
    foreground: root.foreground
    accent: root.accent
    fontFamily: root.fontFamily
    onClicked: root.updateSetting("lowBatteryNotify", !root.lowBatteryNotify)
  }

  Row {
    width: parent.width
    spacing: Style.spacing.xl

    Column {
      spacing: Style.spacing.xs

      PlainText {
        text: root.strings.t("settings.tempUnit")
        color: root.dimColor
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      ButtonGroup {
        value: root.tempUnit
        focusable: false
        foreground: root.foreground
        accent: root.accent
        fontFamily: root.fontFamily
        options: [
          { value: "C", label: "°C" },
          { value: "F", label: "°F" }
        ]
        onChanged: function(v) { root.updateSetting("tempUnit", v) }
      }
    }

    Column {
      spacing: Style.spacing.xs

      PlainText {
        text: root.strings.t("settings.distanceUnit")
        color: root.dimColor
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      ButtonGroup {
        value: root.distanceUnit
        focusable: false
        foreground: root.foreground
        accent: root.accent
        fontFamily: root.fontFamily
        options: [
          { value: "km", label: "km" },
          { value: "mi", label: "mi" }
        ]
        onChanged: function(v) { root.updateSetting("distanceUnit", v) }
      }
    }
  }

  Column {
    width: parent.width
    spacing: Style.spacing.xs

    PlainText {
      text: root.strings.t("settings.panelWidth")
      color: root.dimColor
      font.pixelSize: Style.font.caption
      font.bold: true
    }

    ButtonGroup {
      value: String(root.panelWidth)
      focusable: false
      foreground: root.foreground
      accent: root.accent
      fontFamily: root.fontFamily
      options: [
        { value: "380", label: "380" },
        { value: "450", label: "450" },
        { value: "500", label: "500" },
        { value: "550", label: "550" }
      ]
      onChanged: function(v) { root.updateSetting("panelWidth", parseInt(v, 10) || 450) }
    }
  }

  Toggle {
    width: parent.width
    label: root.strings.t("settings.demoMode")
    description: root.strings.t("settings.demoModeDesc")
    checked: root.demoMode
    foreground: root.foreground
    accent: root.accent
    fontFamily: root.fontFamily
    onClicked: root.updateSetting("demoMode", !root.demoMode)
  }
}
