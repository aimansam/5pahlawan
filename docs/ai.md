# AI Operator Guide

Instructions for an AI assistant working on the 5 Pahlawan codebase. Read this before making changes to any warrior project.

---

## Project Map

Five Rust projects in sibling directories under a shared workspace root:

```
maldev/
├── 5pahlawan/     Hub repo — docs, scripts, no code
├── badang-pahlawan/        Implant + builder (target: x86_64-pc-windows-gnu)
├── jebat-panglima/         C2 server (workspace: server + cli crates)
├── tuah-bendahara/          AV sandbox + chain tester (Docker + Wine)
├── kasturi-laksamana/       Phishing toolkit (workspace: server crate)
└── lekir-peninjau/         Recon (planned — not yet created)
```

Each warrior has its own git repo, its own `Cargo.toml`, and its own README. The 5pahlawan repo is documentation only — no Rust code.

---

## Build Commands

```bash
# Badang — always cross-compile for Windows
cd badang-pahlawan
cargo build --release --target x86_64-pc-windows-gnu
# Binary: target/x86_64-pc-windows-gnu/release/badang-cli.exe (~623 KB)

# Jebat
cd jebat-panglima
cargo build --release
cd web && npm ci && npm run build

# Kasturi
cd kasturi-laksamana
cargo build --release
cd web && npm ci && npm run build

# Tuah
cd tuah-bendahara
cargo build --release
# Sandbox image: tuah-bendahara build
```

Badang has a `gui` feature flag — only add `--features gui` when explicitly asked. The default CLI binary is `badang-cli`.

---

## Repo Conventions

| Convention | Rule |
|-----------|------|
| Language | Rust everywhere. No Python/Go/C unless wrapping an external tool. |
| Config | TOML files in `config/` directory. Struct in `config.rs`. |
| Database | SQLite via rusqlite with `bundled` feature. Single `.db` file. |
| Frontend | React + TypeScript + Vite in `web/` directory. |
| Auth | JWT (jsonwebtoken crate). Default creds: admin/admin. |
| Events | tokio broadcast → WebSocket push to frontend. |
| Logging | tracing + tracing-subscriber with env-filter. |
| CLI | clap v4 with derive. |
| Web framework | axum 0.7.x — route params use `:id` syntax (not `{id}`, that's 0.8+). |
| Wire protocol | Binary little-endian + RC4. Must match between Badang and Jebat byte-for-byte. |

---

## Badang-Specific Rules

Badang is the implant — different rules apply because the binary runs on defended Windows targets.

### Must Do

- **Dynamic API resolution** — resolve Win32 functions at runtime via `crate::resolve::*`. Never call Windows APIs directly by linking.
- **XOR-obfuscated strings** — use the `obf!()` macro for any string that would be signaturable (API names, DLL names, patch bytes). Defined in `src/obf.rs`.
- **cfg(windows) / cfg(not(windows))** — all Windows API calls must be gated. The `not(windows)` stub returns `Err("requires Windows")`. This lets the crate compile and test on Linux.
- **Clean IAT** — only `GetModuleHandleA` and `GetProcAddress` should appear in imports. Everything else is resolved dynamically.
- **No display strings with security keywords** — never put "shellcode", "inject", "evasion", "hook", "bypass", "EDR", or "malware" in user-facing strings, error messages, or help text. Use neutral terms.
- **Cross-compile test** — after any change, verify `cargo check --target x86_64-pc-windows-gnu` passes.

### Must Not Do

- Don't add crate dependencies that pull in Windows API linking (e.g. `windows-sys`, `winapi` with link features). All Win32 access goes through `resolve.rs`.
- Don't add `println!` or `eprintln!` in library code — use `LogSink`. Only `src/bin/cli.rs` and `src/bin/gui.rs` may print directly.
- Don't change the wire protocol without updating Jebat's matching code in `jebat-panglima/server/src/protocol/`.

### Execution Model

```
cli.rs main() → parse args → check_execution_mode() → match command
                                    ↓
              dry_run=true by default, needs -x -c to execute
              exception: "implant" command skips the gate
```

The `implant` command is the target-side auto-beacon — it runs loader checks then enters the beacon loop without `-x -c`. The `comms` command is the interactive operator-side test mode that requires `-x -c`.

---

## Jebat-Specific Rules

- **Wire protocol parity** — `jebat-panglima/server/src/protocol/` must match `badang-pahlawan/src/comms/protocol.rs` byte-for-byte. If you change message framing in one, change both.
- **Listener plugins** — each protocol (HTTPS, DNS, SMB) is a separate module in `server/src/listeners/`. They all share the same protocol layer.
- **Task types** — defined in both `protocol/tasks.rs` (Jebat) and `comms/protocol.rs` (Badang). Keep the enum values and serialization in sync.
- **Web UI** — React app in `web/`. Build with `npm run build`, output goes to `web/dist/`, served by axum via `tower-http::services::ServeDir`.

---

## Tuah-Specific Rules

- **Sandbox image** — Docker image built from `sandbox/Dockerfile`. Multi-stage: builds loadlibrary, downloads Defender definitions, installs Wine + ClamAV + YARA.
- **Chain test** — `tuah-bendahara chain` starts Jebat + Kasturi, runs Badang in Wine inside Docker, verifies beacon checkin via Jebat API. Expects both servers to already be running.
- **AV scan results** — ClamAV and YARA detections are real failures. Defender via loadlibrary under Wine may produce false results — treat "AV Scan" as informational, not blocking.
- **Wine quirks** — set `WINEDLLOVERRIDES=api-ms-win-core-synch-l1-2-0=b` for compatibility. Wine 8.0 is the target version.

---

## Kasturi-Specific Rules

- **Payload formats** — 7 stager types (HTA, LNK, VBS, macro, ISO, HTML smuggling, OneNote). Each is a module in `server/src/payloads/`.
- **Tracking tokens** — base64-encoded `{campaign_id}:{target_id}:{random}`. Public endpoints `/t/`, `/r/`, `/d/` serve these without auth.
- **SMTP** — uses lettre crate. Support direct, relay, and provider API modes.
- **Page cloner** — uses reqwest + scraper to fetch and rewrite pages. Credential capture endpoint is public (no auth).

---

## Git Workflow

- Each warrior is a separate repo with its own `main` branch.
- Commit to `main` directly (no feature branches unless asked).
- Push after every commit — don't batch.
- No co-author attribution lines in commits.
- Commit messages: `type: description` format (feat, fix, docs, refactor, test).

---

## Testing

### Quick Check (all projects)

```bash
# Badang — compiles for both native and Windows target
cd badang-pahlawan
cargo check
cargo check --target x86_64-pc-windows-gnu
cargo test

# Jebat
cd jebat-panglima && cargo check && cargo test

# Kasturi
cd kasturi-laksamana && cargo check && cargo test

# Tuah
cd tuah-bendahara && cargo check && cargo test
```

### Chain Test

```bash
# 1. Start Jebat
cd jebat-panglima && ./target/release/jebat serve -c config/jebat.toml &

# 2. Start Kasturi
cd kasturi-laksamana && ./target/release/kasturi serve &

# 3. Run chain
cd tuah-bendahara && ./target/release/tuah chain ../badang-pahlawan/target/x86_64-pc-windows-gnu/release/badang-cli.exe
```

Expected: CHAIN PASS. The "AV Scan" and "Shell Task" steps may fail under Wine — that's expected and doesn't block the pass.

### AV Scan

```bash
cd tuah-bendahara && ./target/release/tuah scan ../badang-pahlawan/target/x86_64-pc-windows-gnu/release/badang-cli.exe
```

Target: 0 detections across ClamAV, YARA, and Defender.

---

## Common Pitfalls

| Pitfall | Fix |
|---------|-----|
| axum route params with `{id}` | Use `:id` — we're on axum 0.7.x, not 0.8+ |
| Badang won't compile on Linux | Check `cfg(windows)` gates — all Win32 calls need a `cfg(not(windows))` stub |
| Jebat port conflict | Default ports: 9090 (API), 443 (listener). Check `docker ps` for conflicts |
| Wire protocol mismatch | Binary LE framing. If Badang sends 4-byte length prefix, Jebat must read exactly 4 bytes. Test with `tuah-bendahara chain` |
| Defender flags source code | Add Defender exclusion for the workspace directory during development |
| `comms_insecure` vs `ignore_cert_errors` | CLI flag is `--comms-insecure`, struct field is `ignore_cert_errors` in CommsConfig |
| DNS channel needs `--domain` | The `--host` is the resolver IP, `--domain` is the C2 domain for subdomain encoding |
| SQLite WAL files | `.db-shm` and `.db-wal` are runtime — gitignored, don't commit |

---

## File Locations Quick Reference

| What | Where |
|------|-------|
| Badang CLI entry | `badang-pahlawan/src/bin/cli.rs` |
| Badang arg parsing | `badang-pahlawan/src/cli.rs` |
| Wire protocol (Badang) | `badang-pahlawan/src/comms/protocol.rs` |
| Wire protocol (Jebat) | `jebat-panglima/server/src/protocol/` |
| Beacon loop | `badang-pahlawan/src/comms/mod.rs` |
| HTTPS channel | `badang-pahlawan/src/comms/https.rs` |
| DNS channel | `badang-pahlawan/src/comms/dns.rs` |
| SMB channel | `badang-pahlawan/src/comms/smb.rs` |
| XOR string macros | `badang-pahlawan/src/obf.rs` |
| Dynamic API resolution | `badang-pahlawan/src/resolve.rs` |
| Jebat API routes | `jebat-panglima/server/src/api/` |
| Jebat listeners | `jebat-panglima/server/src/listeners/` |
| Kasturi payloads | `kasturi-laksamana/server/src/payloads/` |
| Kasturi tracking | `kasturi-laksamana/server/src/tracking/` |
| Tuah chain test | `tuah-bendahara/src/main.rs` (chain command) |
| Tuah sandbox | `tuah-bendahara/sandbox/Dockerfile` |
| All docs | `5pahlawan/docs/` |
| Roadmap | `badang-pahlawan/docs/roadmap.md` |

---

*For authorized security research and red team operations only.*
