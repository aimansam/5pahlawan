#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
GITHUB="https://github.com/aimansam"

echo "================================================"
echo "  5 PAHLAWAN — SETUP"
echo "================================================"
echo "  Base directory: $BASE_DIR"
echo "================================================"
echo ""

clone_if_missing() {
    local name="$1"
    local dir="$BASE_DIR/$name"
    if [ -d "$dir" ]; then
        echo "[+] $name — already cloned"
    else
        echo "[*] Cloning $name..."
        git clone "$GITHUB/$name.git" "$dir"
        echo "[+] $name — cloned"
    fi
}

clone_if_missing "badang-pahlawan"
clone_if_missing "jebat-panglima"
clone_if_missing "tuah-bendahara"
clone_if_missing "kasturi-laksamana"
# clone_if_missing "lekir-peninjau"  # uncomment when available

echo ""
echo "[+] All warrior repos ready in: $BASE_DIR"
echo ""
echo "Next steps:"
echo "  ./scripts/build-all.sh    Build all warriors"
echo "  ./scripts/status.sh       Check what's ready"
