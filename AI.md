# AI.md — Development Workflow for AI Agents

Guidance for AI coding agents working in **this repo and the sibling warrior repos**. Read this before making changes.

> **Note:** This is the meta/hub repo. The detailed per-warrior rules live in `docs/ai.md` (a full AI operator guide) and in each warrior's own `AI.md`. Read `docs/ai.md` for the complete picture.

---

## What this project is

**5 Pahlawan** is the hub repo for a five-tool red-team framework named after the Malay warriors of the *Hikayat Hang Tuah*. It contains **no Rust code** — only docs and orchestration scripts. The actual tools are sibling repos.

```
maldev/
├── 5pahlawan/     ← you are here (docs + scripts, no code)
├── badang-pahlawan/        implant + builder       (target: x86_64-pc-windows-gnu)
├── jebat-panglima/         C2 server               (workspace: server + cli)
├── tuah-bendahara/          AV sandbox + chain test (Docker + Wine)
├── kasturi-laksamana/       phishing toolkit        (workspace: server)
└── lekir-peninjau/         recon/OSINT             (planned — not yet created)
```

**Naming (warrior + jawatan):** Badang Pahlawan (implant), Jebat Panglima (C2), Tuah Bendahara (sandbox), Kasturi Laksamana (phishing), Lekir Peninjau (recon). Chant: *"Pahlawan fights, Panglima commands, Bendahara tests, Laksamana delivers, Peninjau sees."*

**Kill chain:** `Lekir (recon) → Badang (build) → Tuah (test) → Kasturi (deliver) → Badang (execute) → Jebat (control)`.

---

## The docs to read first

| Doc | What |
|-----|------|
| [**docs/ai.md**](docs/ai.md) | **Full AI operator guide** — per-warrior build commands, conventions, rules, pitfalls. Read this first. |
| docs/killchain.md | Full delivery-to-compromise chain, step by step |
| docs/architecture.md | How warriors connect, wire protocols, what runs where |
| docs/setup.md | Prerequisites + installation |
| Each warrior's `AI.md` | `badang-pahlawan/AI.md`, `jebat-panglima/AI.md`, `tuah-bendahara/AI.md`, `kasturi-laksamana/AI.md` — repo-local workflow docs |

---

## Orchestration Scripts

| Script | What |
|--------|------|
| `scripts/setup.sh` | Clone all warrior repos as siblings under the shared root |
| `scripts/build-all.sh` | Build every warrior (cross-compile Badang, build Jebat/Tuah/Kasturi, build Tuah sandbox image) |
| `scripts/status.sh` | Check repos/binaries/Docker/services/toolchain |
| `scripts/killchain.sh` | Full kill-chain test (prereq → generate → inspect → scan → chain test) |
| `scripts/deliver-staged.sh` | Staged multi-stage delivery (build implant → encrypt → bake stager → host → Jebat → emit wrapper; `--kasturi-laksamana` uploads to Kasturi) |

The scripts assume all warrior repos are **siblings** under a shared parent (`$SCRIPT_DIR/../..`). They clone from `github.com/aimansam/<name>.git`.

---

## Cross-repo rules that matter most

These are the ones that break the framework when violated (full detail in `docs/ai.md`):

1. **Wire protocol parity (Badang ↔ Jebat).** `badang-pahlawan/src/comms/protocol.rs` and `jebat-panglima/server/src/protocol/` must stay byte-for-byte identical (binary LE framing + RC4; 11 task types). Change one → mirror the other. `TaskType` ordering/values are the wire contract — don't renumber.

2. **Badang is the implant — different rules apply.** Dynamic API resolution (`resolve.rs`), XOR-obfuscated strings (`obf.rs`), `cfg(windows)` gating with `cfg(not(windows))` stubs, clean IAT (only `GetModuleHandleA` + `GetProcAddress`), and no security keywords in display strings. The native Linux build must always compile.

3. **Sandbox checkin uses the SMB channel, not HTTPS.** Badang's HTTPS/WinINet channel fails under Wine (WinINet error 12029). Tuah's sandbox tests beacon over **SMB** (raw TCP) — set `comms_channel = "smb"` and pass `--channel smb --check none` to the implant.

4. **axum is 0.7.x** in Jebat and Kasturi — route params use `:id`, not `{id}`.

5. **Every repo gates CI on `cargo clippy -- -D warnings`** — keep clippy clean.

---

## Known gaps (as of this writing)

- **Lekir is planned, not created.** `scripts/setup.sh` has the clone line commented out.

---

## Git workflow

- Each warrior is a separate repo with its own branch (default `main`/`master`).
- Commit messages: `type: description` (feat, fix, docs, refactor, test).
- No co-author attribution lines.
- Push after committing; don't batch.

---

*For authorized security research and red team operations only.*
