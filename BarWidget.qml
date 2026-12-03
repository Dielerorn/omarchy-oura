import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ui"
import "Model.js" as Model

// Oura Ring 4 bar widget + tabbed KeyboardPanel dashboard.
// Left click a bar metric -> open panel directly on that metric's tab.
// Middle click -> manual sync now. Right click -> open Bar & Settings tab.
Panel {
  id: root

  moduleName: "dielerorn.oura"
  ipcTarget: "dielerorn.oura"
  manageIpc: false

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function openTab(name: string): void { root.openToTab(String(name || "").toUpperCase()) }
  }

  readonly property var service: bar && bar.shell ? bar.shell.serviceFor("dielerorn.oura") : null
  readonly property var snapshot: service ? (service.snapshotVersion >= 0 ? service.snapshot : null) : null
  readonly property bool vertical: bar ? bar.vertical : false
  readonly property color foreground: bar ? bar.barForeground : Commons.Color.foreground
  readonly property color panelForeground: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: bar ? bar.urgent : Commons.Color.urgent
  readonly property color dimColor: Qt.darker(panelForeground, 1.45)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  // User-configurable settings from ~/.config/omarchy/shell.json
  readonly property var barMetrics: Model.normalizeBarMetrics(setting("barMetrics", Model.DEFAULT_BAR_METRICS))
  readonly property bool showIcon: !!setting("showIcon", true)
  readonly property string barStyle: String(setting("barStyle", "icons"))
  readonly property string barSeparator: String(setting("barSeparator", "space"))
  readonly property bool colorUrgentScores: !!setting("colorUrgentScores", true)
  readonly property int lowScoreThreshold: Number(setting("lowScoreThreshold", 70)) || 70
  readonly property int lowBatteryThreshold: Number(setting("lowBatteryThreshold", 20)) || 20
  readonly property bool lowBatteryNotify: !!setting("lowBatteryNotify", true)
  readonly property bool autoSync: !!setting("autoSync", true)
  readonly property int refreshIntervalMin: Number(setting("refreshIntervalMin", 20)) || 20
  readonly property string tempUnit: String(setting("tempUnit", "C"))
  readonly property string distanceUnit: String(setting("distanceUnit", "km"))
  readonly property int panelWidth: Number(setting("panelWidth", 450)) || 450
  readonly property bool demoMode: !!setting("demoMode", false)

  readonly property var barSegments: Model.buildBarSegments(snapshot, {
    barMetrics: barMetrics,
    barStyle: barStyle,
    colorUrgentScores: colorUrgentScores,
    lowScoreThreshold: lowScoreThreshold,
    lowBatteryThreshold: lowBatteryThreshold,
    tempUnit: tempUnit
  })

  readonly property string sepString: Model.separatorString(barSeparator)
  readonly property bool iconOnlyMode: vertical || barSegments.length === 0

  readonly property string tooltipSummary: Model.buildTooltip(
    snapshot,
    {
      authenticated: service ? service.authenticated : false,
      error: service ? service.errorMessage : ""
    },
    { tempUnit: tempUnit }
  )

  // Mirror settings directly from `settings` into the session service so we
  // never race QML's binding evaluation order for derived properties.
  function pushSettingsToService() {
    if (!service) return
    service.applySettings({
      autoSync: !!setting("autoSync", true),
      refreshIntervalMin: Number(setting("refreshIntervalMin", 20)) || 20,
      demoMode: !!setting("demoMode", false),
      lowBatteryNotify: !!setting("lowBatteryNotify", true),
      lowBatteryThreshold: Number(setting("lowBatteryThreshold", 20)) || 20
    })
  }

  onServiceChanged: pushSettingsToService()
  onSettingsChanged: pushSettingsToService()
  Component.onCompleted: pushSettingsToService()

  // Persist one or more settings into this widget's shell.json entry.
  function persistSettingsPatch(patch) {
    if (!root.bar || !root.bar.shell || typeof root.bar.shell.updateEntryInline !== "function") return
    var entry = { id: root.moduleName }
    if (root.settings) {
      for (var k in root.settings) {
        if (k !== "id") entry[k] = root.settings[k]
      }
    }
    for (var pk in patch) entry[pk] = patch[pk]
    root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function updateSetting(key, value) {
    var p = {}
    p[key] = value
    persistSettingsPatch(p)
  }

  // Active tab state
  readonly property var tabs: ["TODAY", "SLEEP", "ACTIVITY", "VITALS", "RING", "SETTINGS"]
  property string tab: "TODAY"

  function switchTab(delta) {
    var idx = tabs.indexOf(tab)
    if (idx === -1) idx = 0
    tab = tabs[(idx + delta + tabs.length) % tabs.length]
  }

  function openToTab(targetTab) {
    if (tabs.indexOf(targetTab) !== -1) tab = targetTab
    if (!opened) open()
  }

  function handleBarButton(mouseButton, targetTab) {
    if (mouseButton === Qt.MiddleButton) {
      if (service) service.syncNow()
      return
    }
    if (mouseButton === Qt.RightButton) {
      if (opened && tab === "SETTINGS") close()
      else openToTab("SETTINGS")
      return
    }
    if (opened && (!targetTab || tab === targetTab)) {
      close()
    } else {
      if (targetTab && tabs.indexOf(targetTab) !== -1) tab = targetTab
      else if (!snapshot && service && !service.authenticated && !demoMode) tab = "RING"
      open()
    }
  }

  Commons.Translations {
    id: i18n
    directory: Qt.resolvedUrl("i18n")
  }

  // ---- Bar Representation ------------------------------------------------
  implicitWidth: iconOnlyMode ? iconOnlyButton.implicitWidth : barRow.implicitWidth
  implicitHeight: iconOnlyMode ? iconOnlyButton.implicitHeight : (bar ? bar.barSize : Style.bar.sizeHorizontal)

  // Compact icon-only button (vertical bar, unauthenticated, or icon-only preset)
  BarIconButton {
    id: iconOnlyButton
    visible: root.iconOnlyMode
    anchors.centerIn: parent
    bar: root.bar
    text: Model.GLYPHS.ring
    active: root.opened || (root.service && root.service.syncing)
    tooltipText: root.tooltipSummary
    onPressed: function(b) { root.handleBarButton(b, "") }
  }

  // Rich horizontal bar row (optional ring icon + each configured metric as a clickable segment)
  Row {
    id: barRow
    visible: !root.iconOnlyMode
    anchors.verticalCenter: parent.verticalCenter
    height: root.implicitHeight
    spacing: 0

    BarIconButton {
      visible: root.showIcon
      bar: root.bar
      text: Model.GLYPHS.ring
      slotSize: Style.bar.statusSlot
      active: root.opened || (root.service && root.service.syncing)
      tooltipText: root.tooltipSummary
      onPressed: function(b) { root.handleBarButton(b, "TODAY") }
    }

    Repeater {
      model: root.barSegments

      delegate: Row {
        required property var modelData
        required property int index
        height: barRow.height
        spacing: 0

        PlainText {
          visible: index > 0
          text: root.sepString
          color: Qt.darker(root.foreground, 1.55)
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          anchors.verticalCenter: parent.verticalCenter
        }

        WidgetButton {
          bar: root.bar
          text: modelData.text
          fontSize: Style.font.bodySmall
          horizontalMargin: index === 0 && root.showIcon ? 3 : 4
          foreground: modelData.urgent ? root.urgent : root.foreground
          active: root.opened && root.tab === modelData.tab
          useActiveColor: false
          tooltipText: root.tooltipSummary
          onPressed: function(b) { root.handleBarButton(b, modelData.tab) }
        }
      }
    }
  }

  // ---- Popout Dashboard Panel --------------------------------------------
  property bool popoutBuilt: false

  KeyboardPanel {
    id: popup
    anchorItem: root.iconOnlyMode ? iconOnlyButton : barRow
    bar: root.bar
    owner: root
    open: root.opened
    focusTarget: popoutLoader.item
    contentWidth: popup.fittedContentWidth(Style.space(root.panelWidth))
    contentHeight: Math.round(Math.min(
      Math.max(popup.verticalContentInset, (popoutLoader.item ? popoutLoader.item.implicitHeight : 0) + popup.verticalContentInset),
      popup.availableCardHeight))

    Loader {
      id: popoutLoader
      anchors.fill: parent
      active: root.opened || root.popoutBuilt
      onLoaded: {
        root.popoutBuilt = true
        Qt.callLater(function() {
          if (root.opened && popoutLoader.item) popoutLoader.item.forceActiveFocus()
        })
      }

      sourceComponent: PanelKeyCatcher {
        id: keyCatcher
        anchors.fill: parent
        implicitHeight: panelColumn.implicitHeight
        blocked: ringTabLoader.item ? ringTabLoader.item.textInputFocused : false

        onCloseRequested: root.close()
        onTabRequested: function(dir) { root.switchPanel(dir) }
        onMoveRequested: function(dx, dy) {
          if (dx !== 0) {
            root.switchTab(dx > 0 ? 1 : -1)
          } else if (dy !== 0) {
            var step = Style.space(56)
            var maxY = Math.max(0, bodyFlick.contentHeight - bodyFlick.height)
            bodyFlick.contentY = Math.max(0, Math.min(maxY, bodyFlick.contentY + (dy > 0 ? step : -step)))
          }
        }
        onTextKey: function(t, mods) {
          if (t === "r" && root.service) root.service.syncNow()
        }

        Column {
          id: panelColumn
          width: parent.width
          spacing: Style.spacing.md

          // Hero Header
          PanelHero {
            width: parent.width
            title: root.snapshot && root.snapshot.ring
              ? Model.sanitizeText(Model.hardwareLabel(root.snapshot.ring), 48)
              : i18n.t("app.title")
            detail: root.snapshot && root.snapshot.battery && root.snapshot.battery.level !== null
              ? (Model.batteryGlyph(root.snapshot.battery.level, root.snapshot.battery.charging) + " "
                + Commons.I18n.formatNumber(root.snapshot.battery.level, 0) + "%")
              : (root.demoMode ? i18n.t("badge.demo") : "")
            meta: {
              if (root.service && root.service.syncing) return i18n.t("status.syncing")
              if (root.snapshot && root.snapshot.demo) return i18n.t("status.demoMode")
              if (root.service && root.service.errorMessage !== "") return root.service.errorMessage
              if (root.snapshot && root.snapshot.fetchedAt) {
                return i18n.t("status.syncedMeta").arg(root.snapshot.today.day).arg(Model.fmtAgo(root.snapshot.fetchedAt))
              }
              return root.service && root.service.authenticated
                ? i18n.t("status.ready")
                : i18n.t("status.notConnected")
            }
            foreground: root.panelForeground
            fontFamily: root.fontFamily
            iconComponent: Component {
              PlainText {
                text: Model.GLYPHS.ring
                color: root.accent
                font.family: root.fontFamily
                font.pixelSize: Style.font.display
              }
            }
            trailingControl: Component {
              Row {
                spacing: Style.spacing.xs

                PanelActionButton {
                  iconText: Model.GLYPHS.refresh
                  tooltipText: i18n.t("action.syncTooltip")
                  enabled: !(root.service && root.service.syncing)
                  foreground: root.panelForeground
                  fontFamily: root.fontFamily
                  onClicked: if (root.service) root.service.syncNow()
                }

                PanelActionButton {
                  iconText: Model.GLYPHS.settings
                  tooltipText: i18n.t("tab.settings")
                  foreground: root.tab === "SETTINGS" ? root.accent : root.panelForeground
                  fontFamily: root.fontFamily
                  onClicked: root.tab = (root.tab === "SETTINGS" ? "TODAY" : "SETTINGS")
                }
              }
            }
          }

          // Transient status banner
          BorderSurface {
            visible: !!(root.service && root.service.noticeText !== "")
            width: parent.width
            implicitHeight: noticeTxt.implicitHeight + Style.spacing.md * 2
            radius: Style.cornerRadius
            color: root.service && root.service.noticeIsError
              ? Util.alpha(root.urgent, 0.16)
              : Util.alpha(root.accent, 0.14)
            borderSpec: Border.controlSpec("normal", root.service && root.service.noticeIsError ? root.urgent : root.accent, root.accent)

            PlainText {
              id: noticeTxt
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.margins: Style.spacing.md
              text: root.service ? root.service.noticeText : ""
              color: root.service && root.service.noticeIsError ? root.urgent : root.panelForeground
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }
          }

          // Tab Strip
          Row {
            id: tabRow
            width: parent.width
            spacing: Style.spacing.xs

            Repeater {
              model: [
                { id: "TODAY",    labelKey: "tab.today" },
                { id: "SLEEP",    labelKey: "tab.sleep" },
                { id: "ACTIVITY", labelKey: "tab.activity" },
                { id: "VITALS",   labelKey: "tab.vitals" },
                { id: "RING",     labelKey: "tab.ring" },
                { id: "SETTINGS", labelKey: "tab.bar" }
              ]

              delegate: Button {
                required property var modelData
                text: i18n.t(modelData.labelKey)
                selected: root.tab === modelData.id
                bordered: true
                horizontalPadding: Style.spacing.md
                verticalPadding: Style.spacing.sm
                fontSize: Style.font.caption
                foreground: root.panelForeground
                accent: root.accent
                fontFamily: root.fontFamily
                onClicked: {
                  root.tab = modelData.id
                  bodyFlick.contentY = 0
                }
              }
            }
          }

          PanelSeparator { foreground: root.panelForeground }

          // Scrollable Tab Content Area
          Flickable {
            id: bodyFlick
            width: parent.width
            readonly property real maxBodyHeight: Math.max(Style.space(220), popup.availableCardHeight - Style.space(165))
            height: Math.min(contentHeight, maxBodyHeight)
            contentWidth: width
            contentHeight: tabBodyCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
              id: tabBodyCol
              width: bodyFlick.width
              spacing: Style.spacing.md

              // Empty / Onboarding CTA when on a metric tab without data
              BorderSurface {
                visible: !root.snapshot && root.tab !== "RING" && root.tab !== "SETTINGS"
                width: parent.width
                implicitHeight: emptyCol.implicitHeight + Style.spacing.huge * 2
                radius: Style.cornerRadius
                color: Style.normalFillFor(root.panelForeground, root.accent)
                borderSpec: Border.controlSpec("normal", root.panelForeground, root.accent)

                Column {
                  id: emptyCol
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  anchors.margins: Style.spacing.huge
                  spacing: Style.spacing.md

                  PlainText {
                    text: i18n.t("empty.title")
                    color: root.panelForeground
                    font.bold: true
                    font.pixelSize: Style.font.subtitle
                  }

                  PlainText {
                    text: root.service && root.service.errorMessage !== ""
                      ? root.service.errorMessage
                      : i18n.t("empty.desc")
                    color: root.service && root.service.errorMessage !== "" ? root.urgent : root.dimColor
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                    width: parent.width
                  }

                  Row {
                    spacing: Style.spacing.md

                    Button {
                      text: i18n.t("empty.connectBtn")
                      selected: true
                      bordered: true
                      foreground: root.panelForeground
                      accent: root.accent
                      fontFamily: root.fontFamily
                      onClicked: root.tab = "RING"
                    }

                    Button {
                      text: i18n.t("ring.tryDemo")
                      bordered: true
                      foreground: root.panelForeground
                      accent: root.accent
                      fontFamily: root.fontFamily
                      onClicked: root.updateSetting("demoMode", true)
                    }
                  }
                }
              }

              Loader {
                width: parent.width
                active: root.tab === "TODAY" && !!root.snapshot
                visible: active
                sourceComponent: TabOverview {
                  snapshot: root.snapshot
                  strings: i18n
                  lowScoreThreshold: root.lowScoreThreshold
                  tempUnit: root.tempUnit
                  distanceUnit: root.distanceUnit
                  foreground: root.panelForeground
                  accent: root.accent
                  urgent: root.urgent
                  fontFamily: root.fontFamily
                  onNavigateTab: function(t) { root.tab = t; bodyFlick.contentY = 0 }
                }
              }

              Loader {
                width: parent.width
                active: root.tab === "SLEEP" && !!root.snapshot
                visible: active
                sourceComponent: TabSleep {
                  snapshot: root.snapshot
                  strings: i18n
                  lowScoreThreshold: root.lowScoreThreshold
                  foreground: root.panelForeground
                  accent: root.accent
                  urgent: root.urgent
                  fontFamily: root.fontFamily
                }
              }

              Loader {
                width: parent.width
                active: root.tab === "ACTIVITY" && !!root.snapshot
                visible: active
                sourceComponent: TabActivity {
                  snapshot: root.snapshot
                  strings: i18n
                  lowScoreThreshold: root.lowScoreThreshold
                  distanceUnit: root.distanceUnit
                  foreground: root.panelForeground
                  accent: root.accent
                  urgent: root.urgent
                  fontFamily: root.fontFamily
                }
              }

              Loader {
                width: parent.width
                active: root.tab === "VITALS" && !!root.snapshot
                visible: active
                sourceComponent: TabVitals {
                  snapshot: root.snapshot
                  strings: i18n
                  lowScoreThreshold: root.lowScoreThreshold
                  tempUnit: root.tempUnit
                  foreground: root.panelForeground
                  accent: root.accent
                  urgent: root.urgent
                  fontFamily: root.fontFamily
                }
              }

              Loader {
                id: ringTabLoader
                width: parent.width
                active: root.tab === "RING"
                visible: active
                sourceComponent: TabRing {
                  service: root.service
                  snapshot: root.snapshot
                  strings: i18n
                  bar: root.bar
                  demoMode: root.demoMode
                  lowBatteryThreshold: root.lowBatteryThreshold
                  foreground: root.panelForeground
                  accent: root.accent
                  urgent: root.urgent
                  fontFamily: root.fontFamily
                  onToggleDemoMode: root.updateSetting("demoMode", !root.demoMode)
                }
              }

              Loader {
                width: parent.width
                active: root.tab === "SETTINGS"
                visible: active
                sourceComponent: TabSettings {
                  strings: i18n
                  barMetrics: root.barMetrics
                  barPreviewSegments: root.barSegments
                  showIcon: root.showIcon
                  barStyle: root.barStyle
                  barSeparator: root.barSeparator
                  colorUrgentScores: root.colorUrgentScores
                  lowScoreThreshold: root.lowScoreThreshold
                  lowBatteryThreshold: root.lowBatteryThreshold
                  lowBatteryNotify: root.lowBatteryNotify
                  autoSync: root.autoSync
                  refreshIntervalMin: root.refreshIntervalMin
                  tempUnit: root.tempUnit
                  distanceUnit: root.distanceUnit
                  panelWidth: root.panelWidth
                  demoMode: root.demoMode
                  foreground: root.panelForeground
                  accent: root.accent
                  urgent: root.urgent
                  fontFamily: root.fontFamily
                  onUpdateSetting: function(k, v) { root.updateSetting(k, v) }
                  onApplyPreset: function(m, iconFlag) {
                    root.persistSettingsPatch({ barMetrics: m, showIcon: iconFlag })
                  }
                  onToggleMetric: function(k) {
                    root.updateSetting("barMetrics", Model.toggleBarMetric(root.barMetrics, k))
                  }
                  onMoveMetric: function(k, delta) {
                    root.updateSetting("barMetrics", Model.moveBarMetric(root.barMetrics, k, delta))
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
