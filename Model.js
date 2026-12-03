.pragma library

// Pure data, formatting, bar-layout, and safety helpers for dielerorn.oura.
// Kept framework-free so both QML and automated tests can import it directly.

var GLYPHS = {
  ring: "\u{f0e95}",        // md-circle_double (Oura ring silhouette)
  ringAlt: "\u{f07eb}",     // md-ring
  readiness: "\u{f01a5}",   // md-crown
  sleep: "\u{f0594}",       // md-weather_night
  bed: "\u{f02e3}",         // md-bed
  activity: "\u{f0238}",    // md-fire
  run: "\u{f070e}",         // md-run
  steps: "\u{f0dfa}",       // md-shoe_print
  heart: "\u{f02d1}",       // md-heart
  heartPulse: "\u{f05f6}",  // md-heart_pulse
  pulse: "\u{f0430}",       // md-pulse
  spo2: "\u{f1084}",        // md-lungs
  temp: "\u{f050f}",        // md-thermometer
  stress: "\u{f117b}",      // md-meditation
  resilience: "\u{f0565}",  // md-shield_check
  battery: "\u{f0079}",     // md-battery
  battery80: "\u{f0081}",   // md-battery_80
  battery50: "\u{f007e}",   // md-battery_50
  battery20: "\u{f007b}",   // md-battery_20
  charging: "\u{f0084}",    // md-battery_charging
  bolt: "\u{f140b}",        // md-lightning_bolt
  refresh: "\u{f0450}",     // md-refresh
  settings: "\u{f0493}",    // md-cog
  up: "\u{f0143}",          // md-chevron_up
  down: "\u{f0140}",        // md-chevron_down
  alert: "\u{f05d6}",       // md-alert_circle_outline
  check: "\u{f012c}",       // md-check
  openExt: "\u{f03cc}",     // md-open_in_new
  copy: "\u{f018f}",        // md-content_copy
  clock: "\u{f0954}",       // md-clock
  tag: "\u{f04f9}",         // md-tag
  chart: "\u{f012a}"        // md-chart_line
}

// Ordered catalogue of all metrics users can enable & reorder in the bar.
var BAR_METRICS = [
  { key: "readiness",      icon: GLYPHS.readiness,  shortCode: "R",   label: "RDY", tab: "TODAY",    nameKey: "metric.readiness",      descKey: "metric.readiness.desc" },
  { key: "sleep",          icon: GLYPHS.sleep,      shortCode: "S",   label: "SLP", tab: "SLEEP",    nameKey: "metric.sleep",          descKey: "metric.sleep.desc" },
  { key: "activity",       icon: GLYPHS.activity,   shortCode: "A",   label: "ACT", tab: "ACTIVITY", nameKey: "metric.activity",       descKey: "metric.activity.desc" },
  { key: "sleep_duration", icon: GLYPHS.bed,        shortCode: "",    label: "DUR", tab: "SLEEP",    nameKey: "metric.sleep_duration", descKey: "metric.sleep_duration.desc" },
  { key: "hr",             icon: GLYPHS.heart,      shortCode: "",    label: "HR",  tab: "VITALS",   nameKey: "metric.hr",             descKey: "metric.hr.desc" },
  { key: "rhr",            icon: GLYPHS.heartPulse, shortCode: "",    label: "RHR", tab: "SLEEP",    nameKey: "metric.rhr",            descKey: "metric.rhr.desc" },
  { key: "hrv",            icon: GLYPHS.pulse,      shortCode: "",    label: "HRV", tab: "SLEEP",    nameKey: "metric.hrv",            descKey: "metric.hrv.desc" },
  { key: "steps",          icon: GLYPHS.steps,      shortCode: "",    label: "STP", tab: "ACTIVITY", nameKey: "metric.steps",          descKey: "metric.steps.desc" },
  { key: "calories",       icon: GLYPHS.run,        shortCode: "",    label: "CAL", tab: "ACTIVITY", nameKey: "metric.calories",       descKey: "metric.calories.desc" },
  { key: "stress",         icon: GLYPHS.stress,     shortCode: "",    label: "STR", tab: "VITALS",   nameKey: "metric.stress",         descKey: "metric.stress.desc" },
  { key: "spo2",           icon: GLYPHS.spo2,       shortCode: "",    label: "O2",  tab: "VITALS",   nameKey: "metric.spo2",           descKey: "metric.spo2.desc" },
  { key: "temp",           icon: GLYPHS.temp,       shortCode: "",    label: "TMP", tab: "VITALS",   nameKey: "metric.temp",           descKey: "metric.temp.desc" },
  { key: "battery",        icon: GLYPHS.battery,    shortCode: "",    label: "BAT", tab: "RING",     nameKey: "metric.battery",        descKey: "metric.battery.desc" }
]

var DEFAULT_BAR_METRICS = ["readiness", "sleep", "activity"]

var BAR_PRESETS = [
  { id: "icon",    labelKey: "preset.icon",    metrics: [],                                           showIcon: true },
  { id: "scores",  labelKey: "preset.scores",  metrics: ["readiness", "sleep", "activity"],           showIcon: true },
  { id: "bat",     labelKey: "preset.bat",     metrics: ["readiness", "sleep", "activity", "battery"], showIcon: true },
  { id: "vitals",  labelKey: "preset.vitals",  metrics: ["readiness", "hr", "hrv", "battery"],        showIcon: true },
  { id: "fitness", labelKey: "preset.fitness", metrics: ["activity", "steps", "hr", "battery"],       showIcon: true }
]

var VALID_METRIC_KEYS = {}
for (var _i = 0; _i < BAR_METRICS.length; _i++) {
  VALID_METRIC_KEYS[BAR_METRICS[_i].key] = BAR_METRICS[_i]
}

// Neutralize HTML/rich-text markup and control characters before passing
// untrusted strings to tooltips, notifications, or shared Omarchy widgets.
function sanitizeText(value, maxLen) {
  if (value === undefined || value === null) return ""
  var limit = (typeof maxLen === "number" && maxLen > 0) ? maxLen : 160
  var s = String(value)
  s = s.replace(/<[^>]*>/g, "")
  s = s.replace(/[<>]/g, "")
  s = s.replace(/[\x00-\x1f\x7f]/g, " ")
  s = s.replace(/\s+/g, " ").trim()
  if (s.length > limit) s = s.slice(0, limit - 1).trim() + "…"
  return s
}

function sanitizeMultiline(value, maxLen) {
  if (value === undefined || value === null) return ""
  var limit = (typeof maxLen === "number" && maxLen > 0) ? maxLen : 600
  var lines = String(value).split(/\r?\n/)
  var out = []
  for (var i = 0; i < lines.length && i < 20; i++) {
    var clean = sanitizeText(lines[i], 140)
    if (clean !== "") out.push(clean)
  }
  var joined = out.join("\n")
  if (joined.length > limit) joined = joined.slice(0, limit - 1) + "…"
  return joined
}

function metricMeta(key) {
  return VALID_METRIC_KEYS[String(key)] || null
}

function normalizeBarMetrics(raw) {
  if (!Array.isArray(raw)) return DEFAULT_BAR_METRICS.slice()
  var out = []
  var seen = {}
  for (var i = 0; i < raw.length && out.length < BAR_METRICS.length; i++) {
    var k = String(raw[i] || "")
    if (VALID_METRIC_KEYS[k] && !seen[k]) {
      seen[k] = true
      out.push(k)
    }
  }
  return out
}

function toggleBarMetric(current, key) {
  var list = normalizeBarMetrics(current)
  if (!VALID_METRIC_KEYS[key]) return list
  var idx = list.indexOf(key)
  if (idx !== -1) {
    list.splice(idx, 1)
  } else {
    list.push(key)
  }
  return list
}

function moveBarMetric(current, key, delta) {
  var list = normalizeBarMetrics(current)
  var idx = list.indexOf(key)
  if (idx === -1) return list
  var next = idx + (delta > 0 ? 1 : -1)
  if (next < 0 || next >= list.length) return list
  var tmp = list[next]
  list[next] = list[idx]
  list[idx] = tmp
  return list
}

// Ordered list for the Settings picker: enabled metrics first (in bar order),
// followed by disabled metrics in default catalog order.
function orderedMetricRows(current) {
  var enabled = normalizeBarMetrics(current)
  var rows = []
  var seen = {}
  for (var i = 0; i < enabled.length; i++) {
    var m = VALID_METRIC_KEYS[enabled[i]]
    if (m) {
      seen[m.key] = true
      rows.push({ meta: m, enabled: true, orderIndex: i, enabledCount: enabled.length })
    }
  }
  for (var j = 0; j < BAR_METRICS.length; j++) {
    var m2 = BAR_METRICS[j]
    if (!seen[m2.key]) {
      rows.push({ meta: m2, enabled: false, orderIndex: -1, enabledCount: enabled.length })
    }
  }
  return rows
}

function separatorString(mode) {
  if (mode === "dot") return " · "
  if (mode === "pipe") return " │ "
  return "  "
}

function batteryGlyph(level, charging) {
  if (charging) return GLYPHS.charging
  if (level === null || level === undefined || !isFinite(level)) return GLYPHS.battery
  if (level <= 25) return GLYPHS.battery20
  if (level <= 55) return GLYPHS.battery50
  if (level <= 85) return GLYPHS.battery80
  return GLYPHS.battery
}

function fmtDuration(seconds) {
  if (seconds === null || seconds === undefined || !isFinite(seconds) || seconds < 0) return "—"
  var mins = Math.round(seconds / 60)
  var h = Math.floor(mins / 60)
  var m = mins % 60
  if (h > 0 && m > 0) return h + "h " + m + "m"
  if (h > 0) return h + "h"
  return m + "m"
}

function fmtDurationCompact(seconds) {
  if (seconds === null || seconds === undefined || !isFinite(seconds) || seconds < 0) return "—"
  var mins = Math.round(seconds / 60)
  var h = Math.floor(mins / 60)
  var m = mins % 60
  if (h > 0) return h + "h" + (m < 10 ? "0" + m : m)
  return m + "m"
}

function fmtStepsCompact(steps) {
  if (steps === null || steps === undefined || !isFinite(steps)) return "—"
  if (steps >= 10000) return (steps / 1000).toFixed(1) + "k"
  if (steps >= 1000) return (steps / 1000).toFixed(1) + "k"
  return String(Math.round(steps))
}

function fmtTempDelta(celsius, unit) {
  if (celsius === null || celsius === undefined || !isFinite(celsius)) return "—"
  var isF = String(unit || "C").toUpperCase() === "F"
  var val = isF ? (celsius * 9.0 / 5.0) : celsius
  var sign = val >= 0 ? "+" : ""
  return sign + val.toFixed(1) + (isF ? "°F" : "°C")
}

function fmtDistance(meters, unit) {
  if (meters === null || meters === undefined || !isFinite(meters) || meters <= 0) return "—"
  var isMi = String(unit || "km").toLowerCase() === "mi"
  if (isMi) return (meters / 1609.344).toFixed(1) + " mi"
  return (meters / 1000.0).toFixed(1) + " km"
}

function fmtTimeIso(isoStr) {
  if (!isoStr) return "—"
  var m = String(isoStr).match(/T(\d{2}):(\d{2})/)
  return m ? (m[1] + ":" + m[2]) : "—"
}

function fmtBedtimeOffset(offsetSec) {
  if (offsetSec === null || offsetSec === undefined || !isFinite(offsetSec)) return "—"
  // Oura bedtime offsets are seconds relative to midnight (e.g. -5400 = 22:30, +1800 = 00:30)
  var totalMins = Math.round(offsetSec / 60)
  var wrapped = ((totalMins % 1440) + 1440) % 1440
  var h = Math.floor(wrapped / 60)
  var m = wrapped % 60
  return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m
}

function fmtAgo(epochSec, nowSec) {
  if (!epochSec || !isFinite(epochSec) || epochSec <= 0) return "never"
  var now = (nowSec && isFinite(nowSec)) ? nowSec : Math.floor(Date.now() / 1000)
  var diff = Math.max(0, Math.floor(now - epochSec))
  if (diff < 60) return "just now"
  if (diff < 3600) return Math.floor(diff / 60) + "m ago"
  if (diff < 86400) return Math.floor(diff / 3600) + "h ago"
  return Math.floor(diff / 86400) + "d ago"
}

function titleCase(str) {
  var clean = sanitizeText(str, 64).replace(/_/g, " ")
  if (!clean) return ""
  var titled = clean.replace(/\b\w/g, function(ch) { return ch.toUpperCase() })
  return titled
    .replace(/\bRem\b/g, "REM")
    .replace(/\bHrv\b/g, "HRV")
    .replace(/\bSpo2\b/g, "SpO2")
    .replace(/\bVo2\b/g, "VO2")
    .replace(/\bRhr\b/g, "RHR")
}

function stressShort(summary) {
  var s = String(summary || "").toLowerCase()
  if (s === "restored") return "Restored"
  if (s === "stressful") return "Stressed"
  if (s === "normal") return "Normal"
  return "—"
}

function stressCompact(summary) {
  var s = String(summary || "").toLowerCase()
  if (s === "restored") return "RST"
  if (s === "stressful") return "STR"
  if (s === "normal") return "NRM"
  return "—"
}

function hardwareLabel(ring) {
  if (!ring) return "Oura Ring"
  var hw = String(ring.hardwareType || "").toLowerCase()
  var name = hw === "gen4" ? "Oura Ring 4"
    : (hw === "gen3" ? "Oura Ring Gen 3"
    : (hw === "gen2" ? "Oura Ring Gen 2" : sanitizeText(ring.hardwareType || "Oura Ring", 32)))
  var extras = []
  if (ring.color) extras.push(titleCase(ring.color))
  if (ring.size) extras.push("Size " + ring.size)
  return extras.length > 0 ? (name + " · " + extras.join(" · ")) : name
}

function scoreBand(score) {
  if (score === null || score === undefined || !isFinite(score)) return "none"
  if (score >= 85) return "optimal"
  if (score >= 70) return "good"
  return "pay_attention"
}

function trendDelta(historyList, field) {
  if (!Array.isArray(historyList) || historyList.length < 2) return null
  var latest = historyList[historyList.length - 1]
  var key = field || "score"
  if (!latest || latest[key] === null || latest[key] === undefined) return null
  var sum = 0
  var count = 0
  for (var i = 0; i < historyList.length - 1; i++) {
    var v = historyList[i] ? historyList[i][key] : null
    if (v !== null && v !== undefined && isFinite(v)) {
      sum += Number(v)
      count++
    }
  }
  if (count === 0) return null
  return Math.round(Number(latest[key]) - (sum / count))
}

// Compute rendered bar segments from snapshot + user bar settings.
function buildBarSegments(snapshot, opts) {
  var o = opts || {}
  var metrics = normalizeBarMetrics(o.barMetrics)
  var style = String(o.barStyle || "icons")
  var colorUrgent = o.colorUrgentScores !== false
  var lowScore = isFinite(o.lowScoreThreshold) ? Number(o.lowScoreThreshold) : 70
  var lowBat = isFinite(o.lowBatteryThreshold) ? Number(o.lowBatteryThreshold) : 20
  var tempUnit = String(o.tempUnit || "C")

  if (!snapshot || !snapshot.today) return []

  var t = snapshot.today
  var bat = snapshot.battery
  var segs = []

  for (var i = 0; i < metrics.length; i++) {
    var key = metrics[i]
    var meta = VALID_METRIC_KEYS[key]
    if (!meta) continue

    var valText = ""
    var icon = meta.icon
    var urgent = false
    var rawValue = null

    if (key === "readiness") {
      rawValue = t.readiness ? t.readiness.score : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue)
        urgent = colorUrgent && rawValue < lowScore
      }
    } else if (key === "sleep") {
      rawValue = t.dailySleep ? t.dailySleep.score : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue)
        urgent = colorUrgent && rawValue < lowScore
      }
    } else if (key === "activity") {
      rawValue = t.activity ? t.activity.score : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue)
        urgent = colorUrgent && rawValue < lowScore
      }
    } else if (key === "sleep_duration") {
      rawValue = t.sleep ? t.sleep.totalSleepDuration : null
      if (rawValue && rawValue > 0) {
        valText = fmtDurationCompact(rawValue)
        urgent = colorUrgent && rawValue < 21600 // < 6h
      }
    } else if (key === "hr") {
      rawValue = t.heartRate ? t.heartRate.latestBpm : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue)
      }
    } else if (key === "rhr") {
      rawValue = t.sleep ? t.sleep.lowestHeartRate : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue)
      }
    } else if (key === "hrv") {
      rawValue = t.sleep ? t.sleep.averageHrv : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue) + "ms"
      }
    } else if (key === "steps") {
      rawValue = t.activity ? t.activity.steps : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = fmtStepsCompact(rawValue)
      }
    } else if (key === "calories") {
      rawValue = t.activity ? t.activity.activeCalories : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = String(rawValue)
      }
    } else if (key === "stress") {
      rawValue = t.stress ? t.stress.daySummary : ""
      if (rawValue) {
        valText = style === "compact" ? stressCompact(rawValue) : stressShort(rawValue)
        urgent = colorUrgent && String(rawValue).toLowerCase() === "stressful"
      }
    } else if (key === "spo2") {
      rawValue = t.spo2 ? t.spo2.average : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = Math.round(rawValue) + "%"
        urgent = colorUrgent && rawValue < 95
      }
    } else if (key === "temp") {
      rawValue = t.readiness ? t.readiness.temperatureDeviation : null
      if (rawValue !== null && rawValue !== undefined) {
        valText = fmtTempDelta(rawValue, tempUnit)
        urgent = colorUrgent && Math.abs(rawValue) >= 0.5
      }
    } else if (key === "battery") {
      rawValue = bat ? bat.level : null
      if (rawValue !== null && rawValue !== undefined) {
        icon = batteryGlyph(rawValue, bat && bat.charging)
        valText = (bat && bat.charging && style !== "icons" ? GLYPHS.bolt : "") + String(rawValue) + "%"
        urgent = colorUrgent && !bat.charging && rawValue <= lowBat
      }
    }

    if (valText === "") continue

    var display = valText
    if (style === "icons") {
      display = icon + " " + valText
    } else if (style === "labeled") {
      display = meta.label + " " + valText
    } else {
      // compact
      display = (meta.shortCode !== "" ? meta.shortCode : "") + valText
    }

    segs.push({
      key: key,
      tab: meta.tab,
      icon: icon,
      value: valText,
      text: sanitizeText(display, 32),
      urgent: urgent
    })
  }
  return segs
}

function buildTooltip(snapshot, statusInfo, opts) {
  var o = opts || {}
  var lines = []
  var header = snapshot && snapshot.ring ? hardwareLabel(snapshot.ring) : "Oura Ring"
  if (snapshot && snapshot.demo) header += " (Demo)"
  lines.push(header)

  if (!snapshot || !snapshot.today) {
    if (statusInfo && statusInfo.error) lines.push(statusInfo.error)
    else if (statusInfo && !statusInfo.authenticated) lines.push("Click to connect your Oura account or try Demo Mode")
    else lines.push("Waiting for sync…")
    return sanitizeMultiline(lines.join("\n"), 500)
  }

  var t = snapshot.today
  var scores = []
  if (t.readiness && t.readiness.score !== null) scores.push("Readiness " + t.readiness.score)
  if (t.dailySleep && t.dailySleep.score !== null) scores.push("Sleep " + t.dailySleep.score)
  if (t.activity && t.activity.score !== null) scores.push("Activity " + t.activity.score)
  if (scores.length > 0) lines.push(scores.join(" · "))

  var vitals = []
  if (t.sleep && t.sleep.totalSleepDuration) vitals.push("Slept " + fmtDuration(t.sleep.totalSleepDuration))
  if (t.sleep && t.sleep.averageHrv !== null) vitals.push("HRV " + t.sleep.averageHrv + " ms")
  if (t.sleep && t.sleep.lowestHeartRate !== null) vitals.push("RHR " + t.sleep.lowestHeartRate + " bpm")
  if (vitals.length > 0) lines.push(vitals.join(" · "))

  var dayRow = []
  if (t.activity && t.activity.steps !== null) dayRow.push(t.activity.steps + " steps")
  if (t.heartRate && t.heartRate.latestBpm !== null) dayRow.push("HR " + t.heartRate.latestBpm + " bpm")
  if (t.readiness && t.readiness.temperatureDeviation !== null) {
    dayRow.push("Temp " + fmtTempDelta(t.readiness.temperatureDeviation, o.tempUnit))
  }
  if (dayRow.length > 0) lines.push(dayRow.join(" · "))

  var foot = []
  if (snapshot.battery && snapshot.battery.level !== null) {
    foot.push("Ring " + snapshot.battery.level + "%" + (snapshot.battery.charging ? " charging" : ""))
  }
  if (snapshot.fetchedAt) foot.push("Synced " + fmtAgo(snapshot.fetchedAt))
  if (foot.length > 0) lines.push(foot.join(" · "))

  return sanitizeMultiline(lines.join("\n"), 500)
}
