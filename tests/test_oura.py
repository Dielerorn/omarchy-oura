#!/usr/bin/env python3
"""Unit and UI-safety regression tests for dielerorn.oura.

Covers:
- Untrusted markup sanitization (both Python helper and QML Model.js)
- Fixed HTTPS host allowlist & loopback redirect URI validation
- Strict bounds on collections, numbers, timestamps, and string lengths
- Full Oura API v2 normalization & local baseline strain watch
- Bar metric configuration (normalize, toggle, reorder, styles, urgent thresholds)
- Completeness of i18n/en.json keys referenced across QML files
- Verification that plugin QML files never instantiate raw AutoText `Text {}`
"""

from __future__ import annotations

import fcntl
import importlib.machinery
import importlib.util
import json
import os
import re
import shutil
import socket
import subprocess
import tempfile
import threading
import time
import unittest
from pathlib import Path
from unittest import mock

PLUGIN_DIR = Path(__file__).resolve().parent.parent
HELPER_PATH = PLUGIN_DIR / "bin" / "oura-helper"
MODEL_JS_PATH = PLUGIN_DIR / "Model.js"
EN_JSON_PATH = PLUGIN_DIR / "i18n" / "en.json"


def load_helper_module():
    loader = importlib.machinery.SourceFileLoader("oura_helper", str(HELPER_PATH))
    spec = importlib.util.spec_from_loader("oura_helper", loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


HELPER = load_helper_module()


class HelperSafetyAndParsingTests(unittest.TestCase):
    def test_sanitize_neutralizes_markup_and_controls(self):
        evil = '<img src="https://example.invalid/tracker">Hello\n\x00<b>World</b><'
        cleaned = HELPER.sanitize_text(evil)
        self.assertNotIn("<", cleaned)
        self.assertNotIn(">", cleaned)
        self.assertNotIn("img", cleaned)
        self.assertEqual(cleaned, "Hello World")

    def test_https_host_allowlist(self):
        HELPER.validate_https_url("https://api.ouraring.com/v2/usercollection/daily_sleep")
        HELPER.validate_https_url("https://cloud.ouraring.com/oauth/authorize")
        with self.assertRaises(ValueError):
            HELPER.validate_https_url("http://api.ouraring.com/v2/usercollection/daily_sleep")
        with self.assertRaises(ValueError):
            HELPER.validate_https_url("https://evil.example/v2/usercollection/daily_sleep")

    def test_redirect_uri_validation(self):
        self.assertEqual(
            HELPER.validate_redirect_uri("http://localhost:8742/callback"),
            "http://localhost:8742/callback",
        )
        self.assertEqual(
            HELPER.validate_redirect_uri("http://127.0.0.1:8742/callback"),
            "http://127.0.0.1:8742/callback",
        )
        with self.assertRaises(ValueError):
            HELPER.validate_redirect_uri("https://attacker.example/callback")
        with self.assertRaises(ValueError):
            HELPER.validate_redirect_uri("http://127.0.0.1:80/callback")

    def test_normalization_bounds_and_sanitizes_untrusted_payload(self):
        raw = {
            "daily_readiness": {
                "data": [
                    {
                        "day": "2026-12-03",
                        "score": 999,
                        "temperature_deviation": 12.5,
                        "contributors": {"body_temperature": 150, "<script>": 50},
                    }
                ]
            },
            "enhanced_tag": {
                "data": [
                    {
                        "start_day": "2026-12-03",
                        "custom_name": '<img src="https://evil.invalid/t">Coffee',
                        "comment": "<b>Strong</b> " + ("x" * 500),
                    }
                ]
            },
            "ring_configuration": {
                "data": [
                    {
                        "hardware_type": '<a href="https://evil.invalid">gen4</a>',
                        "design": "stealth",
                        "size": 10,
                        "firmware_version": "2.4.12",
                    }
                ]
            },
            "ring_battery_level": {
                "data": [
                    {
                        "level": 18,
                        "charging": False,
                        "in_charger": False,
                        "timestamp": "2026-12-03T20:00:00Z",
                    }
                ]
            },
        }
        snap = HELPER.normalize_snapshot(raw)
        self.assertTrue(snap["ok"])
        self.assertEqual(snap["today"]["readiness"]["score"], 100)
        self.assertEqual(snap["today"]["readiness"]["temperatureDeviation"], 5.0)
        self.assertEqual(snap["today"]["readiness"]["contributors"]["body_temperature"], 100)
        self.assertEqual(snap["tags"][0]["label"], "Coffee")
        self.assertNotIn("<", snap["tags"][0]["comment"])
        self.assertLessEqual(len(snap["tags"][0]["comment"]), HELPER.MAX_LONG_STRING_LEN)
        self.assertEqual(snap["ring"]["hardwareType"], "gen4")
        self.assertEqual(snap["battery"]["level"], 18)

    def test_baseline_watch_flags_elevated_temp_and_rhr(self):
        readiness = [
            {"day": f"2026-11-2{i}", "temperatureDeviation": 0.0} for i in range(1, 6)
        ] + [{"day": "2026-12-03", "temperatureDeviation": 0.9}]
        sleeps = [
            {"type": "long_sleep", "lowestHeartRate": 50, "averageBreath": 14.0, "averageHrv": 65}
            for _ in range(5)
        ] + [
            {"type": "long_sleep", "lowestHeartRate": 58, "averageBreath": 16.0, "averageHrv": 42}
        ]
        watch = HELPER.compute_baseline_watch(readiness, sleeps)
        self.assertEqual(watch["status"], "major")
        metrics = {s["metric"] for s in watch["signals"]}
        self.assertIn("temperature", metrics)
        self.assertIn("rhr", metrics)
        self.assertIn("breath", metrics)

    def test_configure_stdin_writes_private_credentials(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = os.environ.copy()
            env["XDG_CONFIG_HOME"] = tmp
            env["XDG_CACHE_HOME"] = tmp
            proc = subprocess.run(
                [str(HELPER_PATH), "configure"],
                input=json.dumps(
                    {
                        "client_id": "cid-123",
                        "client_secret": "sec-456",
                        "redirect_uri": "http://localhost:8742/callback",
                    }
                )
                + "\n",
                text=True,
                capture_output=True,
                env=env,
                check=True,
            )
            out = json.loads(proc.stdout)
            self.assertTrue(out["ok"])
            cred_file = Path(tmp) / "omarchy-oura" / "credentials.json"
            self.assertEqual(cred_file.stat().st_mode & 0o777, 0o600)

    def test_https_url_rejects_userinfo_and_nonstandard_port(self):
        with self.assertRaises(ValueError):
            HELPER.validate_https_url("https://user:pass@api.ouraring.com/v2/usercollection/daily_sleep")
        with self.assertRaises(ValueError):
            HELPER.validate_https_url("https://api.ouraring.com:8443/v2/usercollection/daily_sleep")

    def _start_tcp_responder(self, handler):
        srv = socket.create_server(("127.0.0.1", 0))
        port = srv.getsockname()[1]

        def run():
            try:
                srv.settimeout(2.0)
                conn, _ = srv.accept()
                try:
                    conn.settimeout(1.0)
                    try:
                        conn.recv(4096)
                    except OSError:
                        pass
                    handler(conn)
                except OSError:
                    pass
                finally:
                    conn.close()
            except OSError:
                pass
            finally:
                srv.close()

        t = threading.Thread(target=run, daemon=True)
        t.start()
        return port

    def test_redirect_blocked_without_forwarding_credentials(self):
        seen = []

        def send_redirect(conn):
            seen.append(True)
            conn.sendall(
                b"HTTP/1.1 302 Found\r\n"
                b"Location: https://evil.example/steal\r\n"
                b"Content-Length: 0\r\n\r\n"
            )

        port = self._start_tcp_responder(send_redirect)
        with self.assertRaises(HELPER.ApiError) as ctx:
            HELPER.http_json(
                f"http://127.0.0.1:{port}/v2/usercollection/daily_sleep",
                headers={"Authorization": "Bearer secret-token"},
                total_deadline_sec=2.0,
                _conn_factory=HELPER._DeadlineHTTPConnection,
            )
        self.assertEqual(ctx.exception.code, "redirect_blocked")
        self.assertEqual(ctx.exception.status, 302)
        self.assertEqual(len(seen), 1)

    def test_large_connection_close_json_response_reads_cleanly(self):
        payload = json.dumps({"data": [{"v": "x" * 100} for _ in range(400)]}).encode("utf-8")

        def send_large(conn):
            conn.sendall(
                (
                    f"HTTP/1.1 200 OK\r\n"
                    f"Content-Type: application/json\r\n"
                    f"Connection: close\r\n"
                    f"Content-Length: {len(payload)}\r\n\r\n"
                ).encode("ascii")
            )
            for i in range(0, len(payload), 4096):
                conn.sendall(payload[i : i + 4096])

        port = self._start_tcp_responder(send_large)
        res = HELPER.http_json(
            f"http://127.0.0.1:{port}/large",
            total_deadline_sec=3.0,
            _conn_factory=HELPER._DeadlineHTTPConnection,
        )
        self.assertEqual(len(res["data"]), 400)

    def test_storage_rejects_symlink_dir_symlink_file_hardlink_and_bad_perms(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            # 1. Symlinked storage directory is rejected on read and write
            real_dir = root / "real"
            real_dir.mkdir(mode=0o700)
            link_dir = root / "linked"
            link_dir.symlink_to(real_dir)
            with self.assertRaises(HELPER.ApiError):
                HELPER.atomic_write_json(link_dir / "tokens.json", {"access_token": "abc"})
            with self.assertRaises(HELPER.ApiError):
                HELPER.read_json_file(link_dir / "tokens.json")

            # 2. Symlinked file inside private directory is rejected
            priv = root / "priv"
            HELPER.ensure_private_dir(priv)
            outside = root / "outside.json"
            outside.write_text('{"access_token":"x"}', encoding="utf-8")
            os.chmod(outside, 0o600)
            (priv / "tokens.json").symlink_to(outside)
            with self.assertRaises(HELPER.ApiError):
                HELPER.read_json_file(priv / "tokens.json")
            with self.assertRaises(HELPER.ApiError):
                HELPER.atomic_write_json(priv / "tokens.json", {"access_token": "y"})
            (priv / "tokens.json").unlink()

            # 3. Hard-linked file is rejected
            target = priv / "creds.json"
            HELPER.atomic_write_json(target, {"client_id": "a"})
            hard = root / "hardlink.json"
            os.link(target, hard)
            with self.assertRaises(HELPER.ApiError):
                HELPER.read_json_file(target)
            with self.assertRaises(HELPER.ApiError):
                HELPER.atomic_write_json(target, {"client_id": "b"})
            hard.unlink()

            # 4. Overly permissive file (0644) is rejected on read
            os.chmod(target, 0o644)
            with self.assertRaises(HELPER.ApiError):
                HELPER.read_json_file(target)

            # 5. Oversized file is rejected before loading into memory
            os.chmod(target, 0o600)
            target.write_bytes(b"{" + (b" " * 2048) + b"}")
            with self.assertRaises(HELPER.ApiError):
                HELPER.read_json_file(target, max_bytes=128)

            # 6. Lock file refuses symlink and enforces 0600
            (priv / ".oura.lock").symlink_to(outside)
            with self.assertRaises(HELPER.ApiError):
                HELPER._open_private_lock(priv / ".oura.lock")
            (priv / ".oura.lock").unlink()
            dfd, lfd = HELPER._open_private_lock(priv / ".oura.lock")
            try:
                self.assertEqual(os.fstat(lfd).st_mode & 0o777, 0o600)
            finally:
                os.close(lfd)
                os.close(dfd)

    def test_ensure_private_dir_fails_closed_when_chmod_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            priv = Path(tmp) / "priv"
            priv.mkdir(mode=0o755)
            with mock.patch("os.fchmod", side_effect=PermissionError("denied")):
                with self.assertRaises(PermissionError):
                    HELPER.ensure_private_dir(priv)

    def test_total_deadline_interrupts_slowloris_headers_body_and_errors(self):
        # 1. Slowloris header drip (1 byte every 25ms)
        def drip_headers(conn):
            payload = b"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 2\r\n\r\n{}"
            for b in payload:
                conn.sendall(bytes([b]))
                time.sleep(0.025)

        port1 = self._start_tcp_responder(drip_headers)
        t0 = time.monotonic()
        with self.assertRaises(HELPER.ApiError) as ctx1:
            HELPER.http_json(
                f"http://127.0.0.1:{port1}/headers",
                total_deadline_sec=0.18,
                _conn_factory=HELPER._DeadlineHTTPConnection,
            )
        self.assertEqual(ctx1.exception.code, "timeout")
        self.assertLess(time.monotonic() - t0, 0.7)

        # 2. Slowloris 200 body drip (single buffered read cannot stall past deadline)
        def drip_body(conn):
            conn.sendall(b"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 4000\r\n\r\n")
            for _ in range(4000):
                conn.sendall(b" ")
                time.sleep(0.025)

        port2 = self._start_tcp_responder(drip_body)
        t0 = time.monotonic()
        with self.assertRaises(HELPER.ApiError) as ctx2:
            HELPER.http_json(
                f"http://127.0.0.1:{port2}/body",
                total_deadline_sec=0.18,
                _conn_factory=HELPER._DeadlineHTTPConnection,
            )
        self.assertEqual(ctx2.exception.code, "timeout")
        self.assertLess(time.monotonic() - t0, 0.7)

        # 3. Slowloris 500 error body drip is also cut off within deadline
        def drip_error_body(conn):
            conn.sendall(b"HTTP/1.1 500 Internal Server Error\r\nContent-Length: 4000\r\n\r\n")
            for _ in range(4000):
                conn.sendall(b"x")
                time.sleep(0.025)

        port3 = self._start_tcp_responder(drip_error_body)
        t0 = time.monotonic()
        with self.assertRaises(HELPER.ApiError) as ctx3:
            HELPER.http_json(
                f"http://127.0.0.1:{port3}/err",
                total_deadline_sec=0.18,
                _conn_factory=HELPER._DeadlineHTTPConnection,
            )
        self.assertIn(ctx3.exception.code, ("http_error", "timeout"))
        self.assertLess(time.monotonic() - t0, 0.7)

    def test_sync_executor_returns_immediately_on_timeout_without_waiting(self):
        # Even if a worker keeps making slow progress for 5s, _run_jobs_with_deadline
        # aborts connections and exits without blocking in pool.shutdown(wait=True).
        aborted_flag = threading.Event()

        def slow_worker(ep, params, opt, dl, abort_ev, reg):
            class DummyConn:
                def abort(self):
                    aborted_flag.set()

            c = DummyConn()
            reg.register(c)
            try:
                abort_ev.wait(timeout=5.0)
                time.sleep(0.5)  # simulates residual worker teardown after abort
                return {"data": []}
            finally:
                reg.unregister(c)

        t0 = time.monotonic()
        with self.assertRaises(HELPER.ApiError) as ctx:
            HELPER._run_jobs_with_deadline(
                [("daily_sleep", None, False), ("daily_readiness", None, False)],
                slow_worker,
                total_deadline_sec=0.15,
            )
        elapsed = time.monotonic() - t0
        self.assertEqual(ctx.exception.code, "timeout")
        self.assertTrue(aborted_flag.is_set())
        self.assertLess(elapsed, 0.45)

    def test_lock_wait_times_out_when_lock_is_held(self):
        with tempfile.TemporaryDirectory() as tmp:
            priv = Path(tmp) / "priv"
            dfd1, fd1 = HELPER._open_private_lock(priv / ".oura.lock")
            dfd2, fd2 = HELPER._open_private_lock(priv / ".oura.lock")
            try:
                fcntl.flock(fd1, fcntl.LOCK_EX | fcntl.LOCK_NB)
                with self.assertRaises(HELPER.ApiError) as ctx:
                    HELPER._acquire_flock_bounded(fd2, timeout_sec=0.15)
                self.assertEqual(ctx.exception.code, "timeout")
            finally:
                fcntl.flock(fd1, fcntl.LOCK_UN)
                os.close(fd1)
                os.close(dfd1)
                os.close(fd2)
                os.close(dfd2)


class QmlSafetyAndI18nTests(unittest.TestCase):
    def test_no_raw_autotext_in_plugin_qml(self):
        # Every plugin QML file (except ui/PlainText.qml itself) should use PlainText
        # rather than bare `Text {` so Text.AutoText can never sneak in.
        bare_text_re = re.compile(r"(?<![A-Za-z0-9_])Text\s*\{")
        for qml in PLUGIN_DIR.rglob("*.qml"):
            if qml.name == "PlainText.qml":
                continue
            content = qml.read_text(encoding="utf-8")
            self.assertIsNone(
                bare_text_re.search(content),
                f"Bare Text {{}} found in {qml.relative_to(PLUGIN_DIR)} — use PlainText instead",
            )

    def test_all_i18n_keys_exist_in_en_json(self):
        catalog = json.loads(EN_JSON_PATH.read_text(encoding="utf-8"))
        key_re = re.compile(r'(?:strings|i18n)\.t\(\s*"([^"]+)"\s*\)')
        missing = []
        for qml in PLUGIN_DIR.rglob("*.qml"):
            for m in key_re.finditer(qml.read_text(encoding="utf-8")):
                if m.group(1) not in catalog:
                    missing.append((qml.name, m.group(1)))
        # Also check Model.js nameKey/descKey/labelKey entries
        model_src = MODEL_JS_PATH.read_text(encoding="utf-8")
        for m in re.finditer(r'(?:nameKey|descKey|labelKey):\s*"([^"]+)"', model_src):
            if m.group(1) not in catalog:
                missing.append(("Model.js", m.group(1)))
        self.assertEqual(missing, [], f"Missing i18n keys: {missing}")

    def test_model_js_bar_config_and_markup_sanitization(self):
        node = shutil.which("node")
        if not node:
            self.skipTest("node not installed")
        demo = HELPER.generate_demo_snapshot()
        # Inject markup into untrusted ring / error fields to test tooltip sink safety
        demo["ring"]["hardwareType"] = '<img src="https://evil.invalid/x">gen4'
        script = f"""
const fs = require('fs');
const src = fs.readFileSync({json.dumps(str(MODEL_JS_PATH))}, 'utf8').replace(/^\\.pragma library\\s*/, '');
const mod = {{}};
const fn = new Function('exports', src + '; exports.Model = {{ sanitizeText, sanitizeMultiline, normalizeBarMetrics, toggleBarMetric, moveBarMetric, orderedMetricRows, buildBarSegments, buildTooltip }};');
fn(mod);
const M = mod.Model;

const evil = '<img src="https://evil.invalid/tracker"><b>Hello</b>';
if (M.sanitizeText(evil).includes('<') || M.sanitizeText(evil).includes('img')) throw new Error('sanitizeText failed');

let list = M.normalizeBarMetrics(['readiness', 'bogus', 'sleep', 'readiness']);
if (JSON.stringify(list) !== JSON.stringify(['readiness', 'sleep'])) throw new Error('normalize failed');
list = M.toggleBarMetric(list, 'battery');
if (JSON.stringify(list) !== JSON.stringify(['readiness', 'sleep', 'battery'])) throw new Error('toggle add failed');
list = M.moveBarMetric(list, 'battery', -1);
if (JSON.stringify(list) !== JSON.stringify(['readiness', 'battery', 'sleep'])) throw new Error('move failed');
list = M.toggleBarMetric(list, 'readiness');
if (JSON.stringify(list) !== JSON.stringify(['battery', 'sleep'])) throw new Error('toggle remove failed');

const snap = {json.dumps(demo)};
const segs = M.buildBarSegments(snap, {{ barMetrics: ['readiness', 'sleep', 'battery', 'temp'], barStyle: 'labeled', lowScoreThreshold: 90, lowBatteryThreshold: 80, tempUnit: 'F' }});
if (segs.length !== 4) throw new Error('expected 4 segments, got ' + segs.length);
if (!segs[0].urgent) throw new Error('expected readiness urgent below 90');
if (!segs[2].urgent) throw new Error('expected battery urgent below 80');
if (!segs[3].text.includes('°F')) throw new Error('expected Fahrenheit temp');

const tip = M.buildTooltip(snap, {{ authenticated: false, error: '<a href="x">bad</a>' }}, {{ tempUnit: 'C' }});
if (tip.includes('<') || tip.includes('img')) throw new Error('tooltip leaked markup: ' + tip);
console.log('MODEL_JS_OK');
"""
        proc = subprocess.run([node, "-e", script], text=True, capture_output=True, check=True)
        self.assertIn("MODEL_JS_OK", proc.stdout)


if __name__ == "__main__":
    unittest.main()
