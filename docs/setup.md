# Setup Guide

How to get all five warriors installed and running from scratch.

---

## Prerequisites

| Dependency | Required for | Install |
|-----------|-------------|---------|
| **Rust** (stable) | All warriors | `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh` |
| **Docker** | Tuah sandbox | [docs.docker.com/get-docker](https://docs.docker.com/get-docker/) |
| **mingw-w64** | Cross-compiling Badang | `apt install gcc-mingw-w64-x86-64` |
| **Windows target** | Cross-compiling Badang | `rustup target add x86_64-pc-windows-gnu` |
| **Node.js** (18+) | Web UIs (Jebat, Kasturi) | `apt install nodejs npm` or nvm |
| **OpenSSL** | TLS certs for Jebat | `apt install openssl` (usually pre-installed) |

## Quick Setup

```bash
# Clone everything in one go
./scripts/setup.sh

# Or manually:
cd /path/to/workspace
git clone https://github.com/aimansam/5pahlawan.git
git clone https://github.com/aimansam/badang-pahlawan.git
git clone https://github.com/aimansam/jebat-panglima.git
git clone https://github.com/aimansam/tuah-bendahara.git
git clone https://github.com/aimansam/kasturi-laksamana.git
# git clone https://github.com/aimansam/lekir-peninjau.git  # when available
```

All repos must be siblings in the same parent directory. The scripts reference each other via `../badang-pahlawan`, `../jebat-panglima`, etc.

## Build

```bash
# Build everything at once
./scripts/build-all.sh

# Or individually:

# Badang — cross-compile for Windows
cd ../badang
cargo build --release --target x86_64-pc-windows-gnu

# Jebat — native Linux binary
cd ../jebat
cargo build --release

# Tuah — native binary + Docker sandbox image
cd ../tuah
cargo build --release
./target/release/tuah build    # builds the sandbox Docker image

# Kasturi — native binary
cd ../kasturi
cargo build --release
```

## Configuration

### Jebat (C2 Server)

```toml
# jebat-panglima/config/jebat.toml
[server]
api_bind = "0.0.0.0:9090"
db_path = "jebat.db"
log_level = "info"
loot_dir = "loot"

[[listeners]]
protocol = "https"
bind = "0.0.0.0"
port = 4443
beacon_path = "/beacon"
result_path = "/result"
tls_cert = "config/cert.pem"
tls_key = "config/key.pem"
rc4_key = "aabbccddee112233"
```

Generate TLS certs:
```bash
openssl req -x509 -newkey rsa:2048 \
    -keyout jebat-panglima/config/key.pem \
    -out jebat-panglima/config/cert.pem \
    -days 365 -nodes -subj "/CN=localhost"
```

### Tuah (Sandbox)

```toml
# tuah-bendahara/config/tuah.toml
[sandbox]
image = "tuah-sandbox:latest"
network = "host"
rules_dir = "rules"

[jebat]
server = "http://127.0.0.1:9090"
username = "admin"
password = "admin"

[test]
checkin_timeout_secs = 60
task_timeout_secs = 30
exec_timeout_secs = 30
```

### Kasturi (Phishing)

```toml
# kasturi-laksamana/config/kasturi.toml
[server]
api_bind = "127.0.0.1:8080"
db_path = "kasturi.db"
log_level = "info"
tracking_domain = "https://track.example.com"

[smtp]
host = "smtp.example.com"
port = 587
username = "user"
password = "pass"
tls = true
```

## Running

### Start Jebat
```bash
cd ../jebat
./target/release/jebat init-db --config config/jebat.toml
./target/release/jebat serve --config config/jebat.toml
```
Web UI: `http://localhost:9090` (admin/admin)

### Start Kasturi
```bash
cd ../kasturi
./target/release/kasturi serve --config config/kasturi.toml
```
Web UI: `http://localhost:8080`

### Test a Binary
```bash
cd ../tuah

# Quick AV scan
./target/release/tuah scan ../badang-pahlawan/target/x86_64-pc-windows-gnu/release/badang.exe

# Inspect all outputs
./target/release/tuah inspect ../badang-pahlawan/target/x86_64-pc-windows-gnu/release/

# Full chain test (requires Jebat running)
./target/release/tuah test ../badang-pahlawan/target/x86_64-pc-windows-gnu/release/badang.exe
```

### Run Kill Chain Test
```bash
cd ../5pahlawan
./scripts/killchain.sh
```

## Verify Everything Works

```bash
./scripts/status.sh
```

Expected output when everything is built:
```
[+] Badang:  built (x86_64-pc-windows-gnu)
[+] Jebat:  built
[+] Tuah:   built
[+] Tuah:   sandbox image exists
[+] Kasturi: built
[-] Lekir:  not yet (planned)
```

---

*All tools are for authorized security research and red team operations only.*
