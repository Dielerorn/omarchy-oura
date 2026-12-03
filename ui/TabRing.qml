import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../Model.js" as Model

// RING tab: Oura Ring 4 hardware metadata, battery status, and guided OAuth2 sign-in.
Column {
  id: root

  required property var service
  required property var snapshot
  required property var strings
  property var bar: null
  property bool demoMode: false
  property int lowBatteryThreshold: 20
  property color foreground: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  signal toggleDemoMode()

  readonly property bool textInputFocused: clientIdField.activeFocus || clientSecretField.activeFocus || redirectField.activeFocus
  readonly property color dimColor: Qt.darker(foreground, 1.45)
  readonly property var ring: snapshot ? snapshot.ring : null
  readonly property var battery: snapshot ? snapshot.battery : null
  readonly property int halfW: Math.floor((width - Style.spacing.md) / 2)

  width: parent ? parent.width : Style.space(420)
  spacing: Style.spacing.lg

  // Battery & Ring Hardware Summary
  Grid {
    visible: !!(root.battery || root.ring)
    width: parent.width
    columns: 2
    columnSpacing: Style.spacing.md
    rowSpacing: Style.spacing.md

    MetricTile {
      width: root.halfW
      label: root.strings.t("ring.battery")
      iconGlyph: Model.batteryGlyph(root.battery ? root.battery.level : null, root.battery && root.battery.charging)
      value: root.battery && root.battery.level !== null
        ? (Commons.I18n.formatNumber(root.battery.level, 0) + "%" + (root.battery.charging ? " " + Model.GLYPHS.bolt : ""))
        : "—"
      highlightUrgent: !!(root.battery && !root.battery.charging && root.battery.level !== null && root.battery.level <= root.lowBatteryThreshold)
      sub: root.battery
        ? (root.battery.charging ? root.strings.t("ring.charging")
          : (root.battery.inCharger ? root.strings.t("ring.inCharger")
          : (root.battery.timestamp ? root.strings.t("ring.updatedAt").arg(Model.fmtTimeIso(root.battery.timestamp)) : "")))
        : ""
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }

    MetricTile {
      width: root.halfW
      label: root.strings.t("ring.hardware")
      iconGlyph: Model.GLYPHS.ring
      value: root.ring ? Model.titleCase(root.ring.hardwareType === "gen4" ? "Oura Ring 4" : root.ring.hardwareType) : "Oura Ring"
      sub: {
        if (!root.ring) return ""
        var bits = []
        if (root.ring.design) bits.push(Model.titleCase(root.ring.design))
        if (root.ring.size) bits.push(root.strings.t("ring.sizeFmt").arg(root.ring.size))
        if (root.ring.firmwareVersion) bits.push("fw " + root.ring.firmwareVersion)
        return bits.join(" · ")
      }
      foreground: root.foreground
      accent: root.accent
      urgent: root.urgent
      fontFamily: root.fontFamily
    }
  }

  // Account & OAuth 2.0 Connection Section
  PanelSectionHeader {
    text: root.strings.t("ring.accountHeader")
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  BorderSurface {
    width: parent.width
    implicitHeight: authCol.implicitHeight + Style.spacing.xl * 2
    radius: Style.cornerRadius
    color: Style.normalFillFor(root.foreground, root.accent)
    borderSpec: Border.controlSpec("normal", root.foreground, root.accent)

    Column {
      id: authCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.spacing.xl
      spacing: Style.spacing.md

      // Status row
      Row {
        width: parent.width
        spacing: Style.spacing.sm

        PlainText {
          text: root.service && root.service.authenticated ? Model.GLYPHS.check : Model.GLYPHS.alert
          color: root.service && root.service.authenticated ? root.accent : root.dimColor
          font.pixelSize: Style.font.title
          anchors.verticalCenter: parent.verticalCenter
        }

        Column {
          width: parent.width - Style.space(26)
          spacing: Style.spacing.xxs

          PlainText {
            text: root.service && root.service.authenticated
              ? root.strings.t("ring.connected")
              : (root.demoMode ? root.strings.t("ring.demoActive") : root.strings.t("ring.notConnected"))
            color: root.foreground
            font.bold: true
            font.pixelSize: Style.font.body
          }

          PlainText {
            text: root.service && root.service.errorMessage !== ""
              ? root.service.errorMessage
              : (root.service && root.service.authenticated
                ? root.strings.t("ring.lastSyncFmt").arg(Model.fmtAgo(root.service.lastSync))
                : root.strings.t("ring.setupIntro"))
            color: root.service && root.service.errorMessage !== "" ? root.urgent : root.dimColor
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
            width: parent.width
          }
        }
      }

      // Action buttons when already connected
      Row {
        visible: !!(root.service && root.service.authenticated)
        spacing: Style.spacing.md

        Button {
          text: root.service && root.service.syncing ? root.strings.t("action.syncing") : root.strings.t("action.syncNow")
          iconText: Model.GLYPHS.refresh
          bordered: true
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: if (root.service) root.service.syncNow()
        }

        Button {
          text: root.strings.t("ring.signOut")
          bordered: true
          foreground: root.urgent
          accent: root.urgent
          fontFamily: root.fontFamily
          onClicked: if (root.service) root.service.signOut()
        }
      }

      PanelSeparator {
        foreground: root.foreground
      }

      // Guided OAuth 2.0 Credentials Form
      PlainText {
        text: root.strings.t("ring.oauthSteps")
        color: root.dimColor
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
        width: parent.width
      }

      Row {
        spacing: Style.spacing.md

        Button {
          text: root.strings.t("ring.openPortal")
          iconText: Model.GLYPHS.openExt
          bordered: true
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: {
            if (root.bar) root.bar.run("xdg-open " + Util.shellQuote("https://developer.ouraring.com/applications"))
          }
        }

        Button {
          text: root.strings.t("ring.copyRedirect")
          iconText: Model.GLYPHS.copy
          bordered: true
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: {
            var uri = redirectField.text.trim() || (root.service ? root.service.redirectUri : "http://localhost:8742/callback")
            if (root.bar) root.bar.run("printf %s " + Util.shellQuote(uri) + " | wl-copy")
            if (root.service) root.service.notifyBanner(root.strings.t("ring.copiedRedirect"), false)
          }
        }
      }

      Column {
        width: parent.width
        spacing: Style.spacing.xs

        PlainText {
          text: root.strings.t("ring.clientId")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        TextField {
          id: clientIdField
          width: parent.width
          text: root.service ? root.service.clientId : ""
          placeholderText: "Oura OAuth2 Client ID"
          foreground: root.foreground
          accent: root.accent
        }
      }

      Column {
        width: parent.width
        spacing: Style.spacing.xs

        PlainText {
          text: root.strings.t("ring.clientSecret")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        TextField {
          id: clientSecretField
          width: parent.width
          password: true
          placeholderText: root.service && root.service.configured
            ? root.strings.t("ring.secretSavedPlaceholder")
            : "Oura OAuth2 Client Secret"
          foreground: root.foreground
          accent: root.accent
        }
      }

      Column {
        width: parent.width
        spacing: Style.spacing.xs

        PlainText {
          text: root.strings.t("ring.redirectUri")
          color: root.dimColor
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        TextField {
          id: redirectField
          width: parent.width
          text: root.service ? root.service.redirectUri : "http://localhost:8742/callback"
          placeholderText: "http://localhost:8742/callback"
          foreground: root.foreground
          accent: root.accent
        }
      }

      Row {
        spacing: Style.spacing.md

        Button {
          text: root.service && root.service.authInProgress
            ? root.strings.t("ring.waitingBrowser")
            : root.strings.t("ring.saveAndSignIn")
          selected: true
          bordered: true
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: {
            if (root.service) {
              root.service.saveAndSignIn(clientIdField.text, clientSecretField.text, redirectField.text)
              clientSecretField.text = ""
            }
          }
        }

        Button {
          text: root.demoMode ? root.strings.t("ring.exitDemo") : root.strings.t("ring.tryDemo")
          bordered: true
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: root.toggleDemoMode()
        }
      }

      PlainText {
        text: root.strings.t("ring.syncCaveat")
        color: root.dimColor
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
        width: parent.width
      }
    }
  }
}
