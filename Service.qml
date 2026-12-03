import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "Model.js" as Model

// Session-scoped singleton service for dielerorn.oura.
// Mounted once per shell session (bar widgets mount once per monitor and read
// this service via bar.shell.serviceFor("dielerorn.oura")).
// Owns Oura Cloud API v2 polling, cache loading, OAuth flow orchestration, and
// low-battery desktop notifications.
QtObject {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string pluginId: "dielerorn.oura"
  readonly property string helperBin: String(Qt.resolvedUrl("bin/oura-helper")).replace(/^file:\/\//, "")

  // Account / helper status
  property bool configured: false
  property bool authenticated: false
  property string clientId: ""
  property string redirectUri: "http://localhost:8742/callback"

  // Live snapshot from Oura Cloud API v2 (or Demo mode)
  property var snapshot: null
  property int snapshotVersion: 0
  property real lastSync: 0
  property bool syncing: false
  property bool authInProgress: false
  property string errorCode: ""
  property string errorMessage: ""
  property string noticeText: ""
  property bool noticeIsError: false

  // Settings mirrored from bar widget's shell.json entry
  property bool autoSync: true
  property int refreshIntervalMin: 20
  property bool demoMode: false
  property bool lowBatteryNotify: true
  property int lowBatteryThreshold: 20

  // Prevent repeated low-battery alerts during the same discharge cycle
  property bool _lowBatteryNotified: false
  property bool _initialized: false
  property bool _pendingAuthAfterConfigure: false

  function notifyBanner(msg, isErr) {
    noticeText = Model.sanitizeText(msg, 180)
    noticeIsError = !!isErr
    noticeClearTimer.restart()
  }

  function applySettings(cfg) {
    if (!cfg || typeof cfg !== "object") return
    var nextAuto = cfg.autoSync !== undefined ? !!cfg.autoSync : true
    var nextInterval = Number(cfg.refreshIntervalMin)
    if (!isFinite(nextInterval) || nextInterval < 5) nextInterval = 20
    if (nextInterval > 120) nextInterval = 120
    var nextDemo = !!cfg.demoMode
    var nextLowNotify = cfg.lowBatteryNotify !== undefined ? !!cfg.lowBatteryNotify : true
    var nextLowThresh = Number(cfg.lowBatteryThreshold)
    if (!isFinite(nextLowThresh) || nextLowThresh < 5) nextLowThresh = 20
    if (nextLowThresh > 50) nextLowThresh = 50

    var demoChanged = (nextDemo !== demoMode)
    autoSync = nextAuto
    refreshIntervalMin = Math.round(nextInterval)
    demoMode = nextDemo
    lowBatteryNotify = nextLowNotify
    lowBatteryThreshold = Math.round(nextLowThresh)

    if (_initialized && demoChanged) {
      if (demoMode) loadDemo()
      else {
        snapshot = null
        snapshotVersion++
        if (authenticated) {
          loadCached()
          syncNow()
        }
      }
    }
  }

  function refreshStatus() {
    if (!statusProc.running) statusProc.running = true
  }

  function loadCached() {
    if (!cachedProc.running) cachedProc.running = true
  }

  function loadDemo() {
    if (!demoProc.running) demoProc.running = true
  }

  function syncNow() {
    if (demoMode) {
      loadDemo()
      return
    }
    if (!authenticated) {
      errorCode = "not_authenticated"
      errorMessage = "Connect your Oura account in the Ring tab"
      return
    }
    if (syncProc.running) return
    syncing = true
    errorCode = ""
    errorMessage = ""
    syncProc.running = true
  }

  function saveCredentials(cid, csec, ruri) {
    if (configureProc.running) return
    _pendingAuthAfterConfigure = false
    var payload = JSON.stringify({
      client_id: String(cid || "").trim(),
      client_secret: String(csec || "").trim(),
      redirect_uri: String(ruri || "").trim()
    })
    configureProc._payload = payload
    configureProc.running = true
  }

  function saveAndSignIn(cid, csec, ruri) {
    if (configureProc.running || authProc.running) return
    var idTrim = String(cid || "").trim()
    var secTrim = String(csec || "").trim()
    if (!idTrim && !secTrim && configured) {
      startOAuth()
      return
    }
    _pendingAuthAfterConfigure = true
    var payload = JSON.stringify({
      client_id: idTrim,
      client_secret: secTrim,
      redirect_uri: String(ruri || "").trim()
    })
    configureProc._payload = payload
    configureProc.running = true
  }

  function startOAuth() {
    if (authProc.running) return
    authInProgress = true
    errorCode = ""
    errorMessage = ""
    notifyBanner("Opened Oura sign-in in your browser…", false)
    authProc.running = true
  }

  function signOut() {
    if (logoutProc.running) return
    logoutProc.running = true
  }

  function _checkBatteryNotification(snap) {
    if (!snap || snap.demo || !lowBatteryNotify) return
    var bat = snap.battery
    if (!bat || bat.level === null || bat.level === undefined) return
    if (bat.charging || bat.level > lowBatteryThreshold + 5) {
      _lowBatteryNotified = false
      return
    }
    if (!bat.charging && bat.level <= lowBatteryThreshold && !_lowBatteryNotified) {
      _lowBatteryNotified = true
      var msg = Model.sanitizeText("Oura Ring battery is at " + bat.level + "%", 120)
      notifyProc.command = [
        "notify-send", "-a", "Oura Ring", "-u", "normal",
        "Oura Ring Low Battery", msg
      ]
      if (!notifyProc.running) notifyProc.running = true
    }
  }

  function _applySnapshot(rawText) {
    try {
      var parsed = JSON.parse(String(rawText || "{}"))
      if (parsed && parsed.ok) {
        snapshot = parsed
        snapshotVersion++
        lastSync = parsed.fetchedAt || Math.floor(Date.now() / 1000)
        errorCode = ""
        errorMessage = ""
        _checkBatteryNotification(parsed)
      } else if (parsed && parsed.error) {
        errorCode = Model.sanitizeText(parsed.code || "error", 40)
        errorMessage = Model.sanitizeText(parsed.error, 200)
      }
    } catch (e) {
      errorCode = "parse_error"
      errorMessage = "Invalid response from Oura helper"
    }
  }

  // ---- Background helper processes (argv-only, no shell interpolation) ----

  property Process statusProc: Process {
    command: [root.helperBin, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var st = JSON.parse(String(text || "{}"))
          if (st && st.ok) {
            root.configured = !!st.configured
            root.authenticated = !!st.authenticated
            root.clientId = Model.sanitizeText(st.clientId || "", 128)
            root.redirectUri = Model.sanitizeText(st.redirectUri || "http://localhost:8742/callback", 160)
            if (st.lastSync && !root.lastSync) root.lastSync = st.lastSync
          }
        } catch (e) {}
        root._initialized = true
        if (root.demoMode) {
          root.loadDemo()
        } else if (root.authenticated) {
          root.loadCached()
          if (root.autoSync) startupSyncTimer.restart()
        }
      }
    }
  }

  property Process cachedProc: Process {
    command: [root.helperBin, "cached"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var parsed = JSON.parse(String(text || "{}"))
          if (parsed && parsed.ok) {
            root.snapshot = parsed
            root.snapshotVersion++
            root.lastSync = parsed.fetchedAt || root.lastSync
          }
        } catch (e) {}
      }
    }
  }

  property Process demoProc: Process {
    command: [root.helperBin, "demo"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root._applySnapshot(text)
    }
  }

  property Process syncProc: Process {
    command: [root.helperBin, "sync", "--days", "7"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.syncing = false
        root._applySnapshot(text)
      }
    }
    onExited: function(code) {
      root.syncing = false
    }
  }

  property Process configureProc: Process {
    property string _payload: ""
    command: [root.helperBin, "configure"]
    stdinEnabled: true
    onStarted: {
      write(_payload + "\n")
      _payload = ""
    }
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var res = JSON.parse(String(text || "{}"))
          if (res && res.ok) {
            root.configured = true
            root.clientId = Model.sanitizeText(res.clientId || "", 128)
            root.redirectUri = Model.sanitizeText(res.redirectUri || root.redirectUri, 160)
            root.notifyBanner("Saved OAuth credentials", false)
            if (root._pendingAuthAfterConfigure) {
              root._pendingAuthAfterConfigure = false
              root.startOAuth()
            }
          } else {
            root._pendingAuthAfterConfigure = false
            root.notifyBanner((res && res.error) ? res.error : "Could not save credentials", true)
          }
        } catch (e) {
          root._pendingAuthAfterConfigure = false
          root.notifyBanner("Could not save credentials", true)
        }
      }
    }
  }

  property Process authProc: Process {
    command: [root.helperBin, "auth", "--timeout", "180"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.authInProgress = false
        try {
          var res = JSON.parse(String(text || "{}"))
          if (res && res.ok) {
            root.authenticated = true
            root.errorCode = ""
            root.errorMessage = ""
            root.notifyBanner("Connected to Oura — syncing…", false)
            root.syncNow()
          } else {
            var err = (res && res.error) ? res.error : "Oura sign-in did not complete"
            root.errorCode = (res && res.code) ? res.code : "auth_failed"
            root.errorMessage = Model.sanitizeText(err, 200)
            root.notifyBanner(err, true)
          }
        } catch (e) {
          root.notifyBanner("Oura sign-in failed", true)
        }
      }
    }
    onExited: root.authInProgress = false
  }

  property Process logoutProc: Process {
    command: [root.helperBin, "logout"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.authenticated = false
        if (!root.demoMode) {
          root.snapshot = null
          root.snapshotVersion++
        }
        root.lastSync = 0
        root.errorCode = ""
        root.errorMessage = ""
        root.notifyBanner("Signed out of Oura", false)
      }
    }
  }

  property Process notifyProc: Process {
    command: ["true"]
  }

  property Timer startupSyncTimer: Timer {
    interval: 1500
    repeat: false
    onTriggered: {
      if (root.autoSync && root.authenticated && !root.demoMode) root.syncNow()
    }
  }

  property Timer pollTimer: Timer {
    interval: Math.max(5, root.refreshIntervalMin) * 60 * 1000
    running: root.autoSync && root.authenticated && !root.demoMode
    repeat: true
    onTriggered: root.syncNow()
  }

  property Timer noticeClearTimer: Timer {
    interval: 6000
    repeat: false
    onTriggered: root.noticeText = ""
  }

  // Optional shell IPC for scripting / keybindings:
  //   omarchy-shell oura sync
  //   omarchy-shell oura status
  property ShellIpc ipc: ShellIpc {
    target: "oura"
    function sync(): void { root.syncNow() }
    function status(): string {
      return JSON.stringify({
        configured: root.configured,
        authenticated: root.authenticated,
        demoMode: root.demoMode,
        syncing: root.syncing,
        lastSync: root.lastSync,
        error: root.errorMessage
      })
    }
  }

  Component.onCompleted: refreshStatus()
}
