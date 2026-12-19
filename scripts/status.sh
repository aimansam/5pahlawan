#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "================================================"
echo "  5 PAHLAWAN — STATUS"
echo "================================================"
echo "  Base: $BASE_DIR"
echo "================================================"
echo ""

check_repo() {
    local name="$1"
    local dir="$BASE_DIR/$2"
    if [ -d "$dir/.git" ]; then
        local branch=$(cd "$dir" && git rev-parse --abbrev-ref HEAD 2>/dev/null)
        local commit=$(cd "$dir" && git log -1 --format="%h %s" 2>/dev/null | head -c 60)
        echo "[+] $name — repo exists ($branch: $commit)"
        return 0
    else
        echo "[-] $name — repo not found"
        return 1
    fi
}

check_binary() {
    local name="$1"
    local path="$2"
    if [ -f "$path" ]; then
        local size=$(du -h "$path" | cut -f1)
        echo "[+] $name — binary ready ($size)"
        return 0
    else
        echo "[-] $name — not built"
        return 1
    fi
}

# ── Repos ────────────────────────────────────────

echo "REPOS"
echo "-----"
check_repo "Badang"   "badang-pahlawan"
check_repo "Jebat"    "jebat-panglima"
check_repo "Tuah"     "tuah-bendahara"
check_repo "Kasturi"  "kasturi-laksamana"
check_repo "Lekir"    "lekir-peninjau" || echo "    (planned — not started yet)"
echo ""

# ── Binaries ─────────────────────────────────────

echo "BINARIES"
echo "--------"

BADANG_EXE="$BASE_DIR/badang-pahlawan/target/x86_64-pc-windows-gnu/release/badang-cli.exe"
[ ! -f "$BADANG_EXE" ] && BADANG_EXE="$BASE_DIR/badang-pahlawan/target/x86_64-pc-windows-gnu/release/badang.exe"
check_binary "Badang (Windows)" "$BADANG_EXE"

check_binary "Jebat"            "$BASE_DIR/jebat-panglima/target/release/jebat"
check_binary "Tuah"             "$BASE_DIR/tuah-bendahara/target/release/tuah"

KASTURI_BIN="$BASE_DIR/kasturi-laksamana/target/release/kasturi"
[ ! -f "$KASTURI_BIN" ] && KASTURI_BIN="$BASE_DIR/kasturi-laksamana/server/target/release/kasturi"
check_binary "Kasturi"          "$KASTURI_BIN"
echo ""

# ── Docker ───────────────────────────────────────

echo "DOCKER"
echo "------"
if command -v docker &>/dev/null; then
    DOCKER_VER=$(docker --version 2>/dev/null | head -1)
    echo "[+] Docker — $DOCKER_VER"

    if docker image inspect tuah-sandbox:latest >/dev/null 2>&1; then
        SIZE=$(docker image inspect tuah-sandbox:latest --format='{{.Size}}' 2>/dev/null)
        SIZE_MB=$((SIZE / 1024 / 1024))
        echo "[+] Tuah sandbox image — ${SIZE_MB}MB"
    else
        echo "[-] Tuah sandbox image — not built (run: cd ../tuah-bendahara && ./target/release/tuah build)"
    fi
else
    echo "[-] Docker — not installed"
fi
echo ""

# ── Services ─────────────────────────────────────

echo "SERVICES"
echo "--------"

if ss -tln 2>/dev/null | grep -q ":9090 "; then
    echo "[+] Jebat API — listening on :9090"
else
    echo "[-] Jebat API — not running"
fi

if ss -tln 2>/dev/null | grep -q ":4443 "; then
    echo "[+] Jebat HTTPS listener — listening on :4443"
else
    echo "[-] Jebat HTTPS listener — not running"
fi

if ss -tln 2>/dev/null | grep -q ":8080 "; then
    echo "[+] Kasturi — listening on :8080"
else
    echo "[-] Kasturi — not running"
fi

echo ""

# ── Cross-compile toolchain ──────────────────────

echo "TOOLCHAIN"
echo "---------"
if command -v rustc &>/dev/null; then
    echo "[+] Rust — $(rustc --version)"
else
    echo "[-] Rust — not installed"
fi

if rustup target list --installed 2>/dev/null | grep -q x86_64-pc-windows-gnu; then
    echo "[+] Windows target — x86_64-pc-windows-gnu installed"
else
    echo "[-] Windows target — not installed (rustup target add x86_64-pc-windows-gnu)"
fi

if command -v x86_64-w64-mingw32-gcc &>/dev/null; then
    echo "[+] mingw-w64 — $(x86_64-w64-mingw32-gcc --version | head -1)"
else
    echo "[-] mingw-w64 — not installed (apt install gcc-mingw-w64-x86-64)"
fi

if command -v node &>/dev/null; then
    echo "[+] Node.js — $(node --version)"
else
    echo "[-] Node.js — not installed (needed for web UIs)"
fi

echo ""
