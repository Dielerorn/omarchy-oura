# Oura Ring for Omarchy

An Omarchy shell plugin (`bar-widget` + `service`) for the **Oura Ring 4** (and Gen 3) powered by the official Oura Cloud API v2.

Pick and reorder exactly which metrics appear in your status bar, then open a theme-aware `KeyboardPanel` dashboard with Readiness, Sleep stages & hypnogram, Activity & workouts, 30-hour continuous Heart Rate, Cardiovascular Age, VO2 Max, SpO2, Daytime Stress, Resilience, and Ring Battery.

![Oura Ring Omarchy plugin preview](preview.png)

## Install

```bash
omarchy plugin add https://github.com/Dielerorn/omarchy-oura.git --enable
```

Or enable it in a specific bar section:

```bash
omarchy plugin add https://github.com/Dielerorn/omarchy-oura.git
omarchy plugin enable dielerorn.oura --section right
```

## Remove

```bash
omarchy plugin remove dielerorn.oura
```

To also remove your locally stored OAuth credentials, tokens, and cached snapshot:

```bash
rm -rf ~/.config/omarchy-oura ~/.cache/omarchy-oura
```

## Dependencies & Requirements

- **Omarchy** with the Quickshell shell (`omarchy-shell`)
- **`python3`** (standard library only — no third-party Python packages needed)
- Standard Omarchy desktop utilities (`xdg-open`, `wl-copy`, `notify-send`) — all shipped with Omarchy
- **Active Oura Membership** (Oura API v2 requires a membership and returns `403` without one)
- **No elevated privileges required** — runs entirely in user space

## One-Time OAuth 2.0 Setup

Oura retired Personal Access Tokens in December 2025, so Oura API v2 uses OAuth 2.0:

1. Click the Oura icon in your bar and open the **Ring** tab (or click **Demo Data** first to preview the full dashboard and tune your bar layout before signing in).
2. Click **Oura Portal** (`https://developer.ouraring.com/applications`) and create a personal OAuth 2.0 application:
   - **Redirect URI:** `http://localhost:8742/callback` (use the **Copy Redirect URI** button in the panel)
   - **Scopes:** keep all 11 scopes enabled (`email`, `personal`, `daily`, `heartrate`, `tag`, `workout`, `session`, `spo2`, `ring_configuration`, `stress`, `heart_health`)
3. Paste your **Client ID** and **Client Secret** into the **Ring** tab and click **Save & Sign In**.
4. Approve access in your browser. Credentials and OAuth tokens are written atomically with `0600` permissions inside `~/.config/omarchy-oura/` (never stored in `shell.json`) and refreshed automatically.

## Features

### Configurable Bar Readout

Open the **Bar** tab (or right-click the bar widget) to customize everything live with a real-time bar preview:

- **13 toggleable & reorderable bar metrics:** Readiness, Sleep, Activity, Sleep Duration, Latest Heart Rate, Lowest Resting HR, Average HRV, Steps, Active Calories, Daytime Stress, Blood Oxygen (SpO2), Skin Temp Delta, and Ring Battery.
- **5 one-click presets:** *Icon only*, *Big 3 Scores*, *Scores + Battery*, *Vitals*, and *Fitness*.
- **Formatting:** `icons`, `compact`, or `labeled` styles; `space`, `dot`, or `pipe` separators; optional ring icon; urgent theme highlighting below configurable low-score and low-battery thresholds; vertical bar fallback.
- **Direct navigation:** Left-clicking any metric in the bar opens the panel straight to that metric's tab. Middle-click triggers an immediate sync.

### Six Dashboard Tabs

- **Today:** Readiness, Sleep, and Activity score cards with 7-day trend deltas, Rest Mode banner, local 7-day Baseline Strain Watch (explicitly labeled as a local baseline check, not Oura Symptom Radar), vitals grid, 7-day Readiness trend graph, optimal bedtime window, and recent tags.
- **Sleep:** Duration, bedtime/wake times, efficiency, latency, restless periods, Deep/REM/Light/Awake breakdown bar, 5-minute sleep hypnogram, nightly HR and HRV charts, naps, and all 7 sleep contributors.
- **Activity:** Daily active calorie goal bar, steps, walking distance, high/medium/low/sedentary breakdown, MET intensity timeline, recent workouts, meditation/breathing sessions, and activity contributors.
- **Vitals:** 30-hour continuous Heart Rate graph, Cardiovascular Age & Pulse Wave Velocity, Cardio Capacity (VO2 Max), nightly SpO2 & Breathing Disturbance Index, Daytime Stress summary, Resilience level & contributors, and Readiness contributors.
- **Ring:** Hardware generation/size/firmware, ring battery & charging state, OAuth 2.0 connection manager, and Demo Mode toggle.
- **Bar:** Full bar customizer, periodic sync toggle & interval, low-battery notification toggle, `°C`/`°F` and `km`/`mi` units, and panel width.

### API Scope & Limitations

Data comes directly from Oura's official Cloud API v2 (`https://api.ouraring.com/v2/usercollection/*`) and updates shortly after your Oura mobile app syncs your ring. Metrics that Oura keeps mobile-app-only (the intraday 15-minute stress curve, daytime HRV, official Symptom Radar, Cycle Insights/Pregnancy, Meals, and Oura Advisor) are not exposed by the public API.

## Network & Privacy

- All API calls use fixed HTTPS endpoints on `api.ouraring.com` and `cloud.ouraring.com` with 15-second timeouts and strict response-size bounds.
- Periodic background polling is disclosed in the **Bar** tab and can be turned off at any time for manual-only syncing.
- Local OAuth callback listening during sign-in binds strictly to loopback (`127.0.0.1` and `::1`) and closes immediately after authorization completes.
- All plugin text renders as `Text.PlainText` and untrusted strings are sanitized before reaching tooltips or desktop notifications.

## Keyboard Shortcuts & IPC

Inside the open panel:

- `h` / `l` or `←` / `→` — switch tabs
- `j` / `k` or `↑` / `↓` — scroll
- `r` — sync now
- `Tab` / `Shift+Tab` — switch to neighboring Omarchy bar panels
- `Esc` — close

Shell IPC commands (for keybindings or scripts):

```bash
omarchy-shell dielerorn.oura toggle
omarchy-shell dielerorn.oura openTab SLEEP
omarchy-shell oura sync
omarchy-shell oura status
```

## Development & Tests

The repository is the plugin directory directly (no symlinks):

```bash
python3 tests/test_oura.py -v
omarchy plugin validate .
```

## License

MIT — see [LICENSE](LICENSE).
