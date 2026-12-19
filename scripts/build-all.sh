#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

PASS=0
FAIL=0

echo "================================================"
echo "  5 PAHLAWAN — BUILD ALL"
echo "================================================"
echo ""

build() {
    local name="$1"
    local dir="$2"
    local cmd="$3"

    if [ ! -d "$dir" ]; then
        echo "[!] $name — repo not found at $dir"
        echo "    Run ./scripts/setup.sh first"
        FAIL=$((FAIL + 1))
        return
    fi

    echo "[*] Building $name..."
    if (cd "$dir" && eval "$cmd" 2>&1 | tail -3); then
        echo "[+] $name — built"
        PASS=$((PASS + 1))
    else
        echo "[!] $name — build failed"
        FAIL=$((FAIL + 1))
    fi
    echo ""
}

# ── Badang (cross-compile for Windows) ───────────

if ! rustup target list --installed | grep -q x86_64-pc-windows-gnu; then
    echo "[*] Adding Windows cross-compile target..."
    rustup target add x86_64-pc-windows-gnu
fi

build "Badang" \
    "$BASE_DIR/badang-pahlawan" \
    "cargo build --release --target x86_64-pc-windows-gnu"

# ── Jebat ────────────────────────────────────────

build "Jebat" \
    "$BASE_DIR/jebat-panglima" \
    "cargo build --release"

# ── Tuah ─────────────────────────────────────────

build "Tuah" \
    "$BASE_DIR/tuah-bendahara" \
    "cargo build --release"

# ── Tuah sandbox image ──────────────────────────

if [ -d "$BASE_DIR/tuah-bendahara" ] && [ -f "$BASE_DIR/tuah-bendahara/target/release/tuah" ]; then
    if docker image inspect tuah-sandbox:latest >/dev/null 2>&1; then
        echo "[+] Tuah sandbox image — already built"
        PASS=$((PASS + 1))
    else
        echo "[*] Building Tuah sandbox Docker image (this takes a few minutes)..."
        if (cd "$BASE_DIR/tuah-bendahara" && ./target/release/tuah build 2>&1 | tail -3); then
            echo "[+] Tuah sandbox image — built"
            PASS=$((PASS + 1))
        else
            echo "[!] Tuah sandbox image — build failed"
            FAIL=$((FAIL + 1))
        fi
    fi
    echo ""
fi

# ── Kasturi ──────────────────────────────────────

build "Kasturi" \
    "$BASE_DIR/kasturi-laksamana" \
    "cargo build --release"

# ── Summary ──────────────────────────────────────

TOTAL=$((PASS + FAIL))
echo "================================================"
echo "  BUILD COMPLETE: $PASS/$TOTAL passed"
echo "================================================"

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
