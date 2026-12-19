#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

PASS=0
FAIL=0
SKIP=0

echo "================================================"
echo "  5 PAHLAWAN — KILL CHAIN TEST"
echo "================================================"
echo ""

step() {
    local label="$1"
    echo "── $label ──────────────────────────────────"
}

pass() { echo "[+] $1"; PASS=$((PASS + 1)); }
fail() { echo "[!] $1"; FAIL=$((FAIL + 1)); }
skip() { echo "[-] $1 (skipped)"; SKIP=$((SKIP + 1)); }

# ── Phase 1: Check prerequisites ────────────────

step "PHASE 1: Prerequisites"

TUAH_BIN="$BASE_DIR/tuah-bendahara/target/release/tuah"
JEBAT_BIN="$BASE_DIR/jebat-panglima/target/release/jebat"
BADANG_DIR="$BASE_DIR/badang-pahlawan"

if [ -f "$TUAH_BIN" ]; then
    pass "Tuah binary found"
else
    fail "Tuah binary not found — run: cd ../tuah-bendahara && cargo build --release"
    echo "    Cannot continue without Tuah."
    exit 1
fi

if [ -f "$JEBAT_BIN" ]; then
    pass "Jebat binary found"
    HAS_JEBAT=1
else
    skip "Jebat binary not found — chain test will be skipped"
    HAS_JEBAT=0
fi

if docker image inspect tuah-sandbox:latest >/dev/null 2>&1; then
    pass "Tuah sandbox image found"
else
    fail "Tuah sandbox image not found — run: cd ../tuah-bendahara && ./target/release/tuah build"
    echo "    Cannot continue without sandbox image."
    exit 1
fi

BADANG_EXE="$BADANG_DIR/target/x86_64-pc-windows-gnu/release/badang-cli.exe"
[ ! -f "$BADANG_EXE" ] && BADANG_EXE="$BADANG_DIR/target/x86_64-pc-windows-gnu/release/badang.exe"

if [ -f "$BADANG_EXE" ]; then
    pass "Badang binary found: $(basename "$BADANG_EXE")"
    HAS_BADANG=1
else
    skip "Badang binary not found — generate phase will be skipped"
    HAS_BADANG=0
fi

echo ""

# ── Phase 2: Generate test payloads ─────────────

step "PHASE 2: Generate test payloads"

OUTDIR="$SCRIPT_DIR/../.killchain-output"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

if [ "$HAS_BADANG" -eq 1 ]; then
    echo "[*] Generating payloads with Badang..."

    gen() {
        local label="$1"; shift
        if (cd "$BADANG_DIR" && cargo run --release --target x86_64-pc-windows-gnu -- "$@" 2>/dev/null); then
            pass "Generated: $label"
        else
            fail "Failed: $label"
        fi
    }

    gen "loader.exe (EXE, nop)" \
        generate --payload nop --package exe --output "$OUTDIR/loader.exe"

    gen "sideload.dll (DLL, nop)" \
        generate --payload nop --package dll --output "$OUTDIR/sideload.dll"

    gen "stager.ps1 (PowerShell, nop)" \
        generate --payload nop --package ps1 --output "$OUTDIR/stager.ps1"

    gen "dropper.cs (CSharp, nop)" \
        generate --payload nop --package csharp --output "$OUTDIR/dropper.cs"
else
    skip "Badang not built — creating dummy test files"
    echo -ne 'MZ\x90\x00' > "$OUTDIR/loader.exe"
    echo -ne 'MZ\x90\x00' > "$OUTDIR/sideload.dll"
    echo 'Write-Host "test"' > "$OUTDIR/stager.ps1"
    echo 'using System;' > "$OUTDIR/dropper.cs"
    echo '<html><body><script>alert(1)</script></body></html>' > "$OUTDIR/download.html"
    echo '<HTA:APPLICATION><script language="VBScript">MsgBox "test"</script>' > "$OUTDIR/update.hta"
    echo 'MsgBox "test"' > "$OUTDIR/invoice.vbs"
    pass "Created dummy test files"
fi

echo ""

# ── Phase 3: Inspect with Tuah ──────────────────

step "PHASE 3: Tuah inspect"

if "$TUAH_BIN" inspect "$OUTDIR" 2>/dev/null; then
    pass "Tuah inspect completed"
else
    fail "Tuah inspect failed"
fi

echo ""

# ── Phase 4: Scan with Tuah ─────────────────────

step "PHASE 4: Tuah scan"

SCAN_PASS=0
SCAN_FAIL=0

for f in "$OUTDIR"/*; do
    [ -f "$f" ] || continue
    NAME=$(basename "$f")
    if "$TUAH_BIN" scan "$f" >/dev/null 2>&1; then
        echo "    [+] scan $NAME — ok"
        SCAN_PASS=$((SCAN_PASS + 1))
    else
        echo "    [!] scan $NAME — failed"
        SCAN_FAIL=$((SCAN_FAIL + 1))
    fi
done

if [ "$SCAN_FAIL" -eq 0 ]; then
    pass "All $SCAN_PASS files scanned"
else
    fail "$SCAN_FAIL/$((SCAN_PASS + SCAN_FAIL)) scans failed"
fi

echo ""

# ── Phase 5: Chain test (Jebat → Tuah → Badang) ─

step "PHASE 5: Chain test (requires Jebat)"

if [ "$HAS_JEBAT" -eq 0 ]; then
    skip "Jebat not available — chain test skipped"
elif [ "$HAS_BADANG" -eq 0 ]; then
    skip "Badang EXE not available — chain test skipped"
else
    JEBAT_RUNNING=0
    # C2/comm channel constants — defined up front so the Tuah config
    # (written below) can reference them whether or not Jebat is already
    # running on :9090.
    JEBAT_SMB_PORT=4445
    RC4_KEY="aabbccddee112233"
    if ss -tln 2>/dev/null | grep -q ":9090 "; then
        JEBAT_RUNNING=1
        pass "Jebat already running on :9090"
    else
        echo "[*] Starting Jebat..."
        JEBAT_CONF="$SCRIPT_DIR/../.kc-jebat.toml"

        # Always generate the config so the SMB listener (required for the
        # Wine-based checkin test) is guaranteed to be present.
        cat > "$JEBAT_CONF" <<TOML
[server]
api_bind = "0.0.0.0:9090"
db_path = "/tmp/kc-jebat.db"
log_level = "warn"
loot_dir = "/tmp/kc-jebat-loot"

[[listeners]]
protocol = "https"
bind = "0.0.0.0"
port = 4443
beacon_path = "/beacon"
result_path = "/result"
tls_cert = "$BASE_DIR/jebat-panglima/config/cert.pem"
tls_key = "$BASE_DIR/jebat-panglima/config/key.pem"
rc4_key = "$RC4_KEY"

[[listeners]]
protocol = "smb"
bind = "0.0.0.0"
port = $JEBAT_SMB_PORT
rc4_key = "$RC4_KEY"
TOML

        "$JEBAT_BIN" serve --config "$JEBAT_CONF" &
        JEBAT_PID=$!

        cleanup() {
            [ -n "$JEBAT_PID" ] && kill "$JEBAT_PID" 2>/dev/null || true
            rm -f "$JEBAT_CONF" /tmp/kc-jebat.db
            rm -rf /tmp/kc-jebat-loot
        }
        trap cleanup EXIT

        sleep 2

        if kill -0 "$JEBAT_PID" 2>/dev/null; then
            pass "Jebat started (PID $JEBAT_PID)"
            JEBAT_RUNNING=1
        else
            fail "Jebat failed to start"
        fi
    fi

    if [ "$JEBAT_RUNNING" -eq 1 ]; then
        TUAH_CONF="$SCRIPT_DIR/../.kc-tuah.toml"
        cat > "$TUAH_CONF" <<TOML
[sandbox]
image = "tuah-sandbox:latest"
network = "host"
rules_dir = "$BASE_DIR/tuah-bendahara/rules"

[jebat]
server = "http://127.0.0.1:9090"
username = "admin"
password = "admin"
rc4_key = "$RC4_KEY"
comms_port = $JEBAT_SMB_PORT
comms_channel = "smb"

[test]
checkin_timeout_secs = 60
task_timeout_secs = 30
exec_timeout_secs = 30
TOML

        echo "[*] Running Tuah chain test with Badang EXE..."
        if "$TUAH_BIN" test --config "$TUAH_CONF" "$BADANG_EXE" 2>&1 | tail -5; then
            pass "Chain test completed"
        else
            fail "Chain test failed"
        fi

        rm -f "$TUAH_CONF"
    fi
fi

echo ""

# ── Summary ──────────────────────────────────────

TOTAL=$((PASS + FAIL + SKIP))
echo "================================================"
echo "  KILL CHAIN: $PASS passed, $FAIL failed, $SKIP skipped ($TOTAL total)"
echo "================================================"

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
