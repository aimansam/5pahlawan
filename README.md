# 5 PAHLAWAN

```
██████╗ ██████╗  █████╗ ██╗  ██╗██╗      █████╗ ██╗    ██╗ █████╗ ███╗   ██╗
██╔══██╗██╔══██╗██╔══██╗██║  ██║██║     ██╔══██╗██║    ██║██╔══██╗████╗  ██║
██████╔╝████████║███████║███████║██║     ███████║██║ █╗ ██║███████║██╔██╗ ██║
██╔═══╝ ██╔══██║██╔══██║██╔══██║██║     ██╔══██║██║███╗██║██╔══██║██║╚██╗██║
██║     ██║  ██║██║  ██║██║  ██║███████╗██║  ██║╚███╔███╔╝██║  ██║██║ ╚████║
╚═╝     ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝ ╚══╝╚══╝ ╚═╝  ╚═╝╚═╝ ╚═══╝
```

Five warriors from the *Hikayat Hang Tuah* — a complete red team toolkit covering reconnaissance through post-exploitation.

## The 5 Warriors

Each warrior holds a **jawatan** (court office) that names the job. Two words: warrior + office = identity and function in one.

| # | Warrior + Jawatan | Role | Repo |
|---|-------------------|------|------|
| 1 | **Badang Pahlawan** — *the Warrior* | Implant builder + target-side agent | [badang](https://github.com/aimansam/badang-pahlawan) |
| 2 | **Jebat Panglima** — *the Commander* | C2 server — listeners, task queue, operator UI | [jebat](https://github.com/aimansam/jebat-panglima) |
| 3 | **Tuah Bendahara** — *the Keeper* | Binary testing sandbox — Docker + Wine + 3 AV engines | [tuah](https://github.com/aimansam/tuah-bendahara) |
| 4 | **Kasturi Laksamana** — *the Admiral* | Phishing toolkit — campaigns, payloads, tracking | [kasturi](https://github.com/aimansam/kasturi-laksamana) |
| 5 | **Lekir Peninjau** — *the Scout* | Recon/OSINT — subdomain enum, email harvest, fingerprint | [lekir](https://github.com/aimansam/lekir-peninjau) |

The chant: **"Pahlawan fights, Panglima commands, Bendahara tests, Laksamana delivers, Peninjau sees."**

## Kill Chain

```
Lekir        Badang       Tuah         Kasturi      Badang       Jebat
(recon)  →  (build)   →  (test)   →  (deliver) →  (execute) →  (control)
  scout      strongman    warrior       lure        strongman    commander
    │            │            │            │            │            │
    │  targets   │  binary    │  clean?    │  email     │  beacon    │  tasks
    ├───────────►├───────────►├───────────►├───────────►├───────────►│
    │            │            │            │            │            │
    │ emails     │ .exe       │ AV scan    │ HTA/LNK   │ checkin    │ shell
    │ domains    │ .dll       │ classify   │ ISO/VBS    │ inject     │ creds
    │ infra      │ .ps1       │ execute    │ macro      │ persist    │ lateral
    │ breaches   │ .cs        │ checkin    │ smuggle    │ comms      │ exfil
    │            │ .bin       │ report     │ track      │ post-ex    │ tunnel
```

## Quick Start

```bash
# 1. Clone everything
./scripts/setup.sh

# 2. Build all warriors
./scripts/build-all.sh

# 3. Check status
./scripts/status.sh

# 4. Run the full kill chain test
./scripts/killchain.sh
```

## Directory Layout

This repo expects all warrior repos to be siblings in the same directory:

```
maldev/
├── 5pahlawan/      ← you are here
│   ├── docs/           Kill chain doc, architecture, setup guide
│   └── scripts/        Build, test, and orchestration scripts
├── badang-pahlawan/         ← implant builder + agent
├── jebat-panglima/          ← C2 server
├── tuah-bendahara/           ← testing sandbox
├── kasturi-laksamana/        ← phishing toolkit
└── lekir-peninjau/          ← recon/OSINT (planned)
```

## Documentation

| Doc | What |
|-----|------|
| [Kill Chain](docs/killchain.md) | Full delivery-to-compromise chain — all 5 warriors step by step |
| [Architecture](docs/architecture.md) | How the warriors connect, what runs where, wire protocols |
| [Setup](docs/setup.md) | Prerequisites, installation, building from source |
| [Roadmap](https://github.com/aimansam/badang-pahlawan/blob/main/docs/roadmap.md) | Detailed per-project phases, tech stack, build order |

## Scripts

| Script | What |
|--------|------|
| `scripts/setup.sh` | Clone all warrior repos side by side |
| `scripts/build-all.sh` | Build every warrior (cross-compile Badang, build Jebat/Tuah/Kasturi) |
| `scripts/status.sh` | Check which warriors are built, Docker images present, services running |
| `scripts/killchain.sh` | Full kill chain test: build → generate payloads → inspect → chain test |

## Tech Stack

All warriors share:

| Layer | Choice |
|-------|--------|
| Language | Rust |
| Async | tokio |
| HTTP | axum (servers), reqwest (clients) |
| Database | SQLite (rusqlite) |
| Config | TOML |
| CLI | clap |
| Frontend | React + TypeScript |
| Containers | Docker |

## Status

| Warrior | Status |
|---------|--------|
| Badang | All 5 phases complete (core + comms + loader + post-ex) |
| Jebat | All 6 phases complete (server + UI + files + tasking + listeners + CLI) |
| Tuah | Complete (sandbox + 3 AV engines + multi-binary inspect) |
| Kasturi | All 4 phases complete (campaigns + payloads + tracking + domains) |
| Lekir | Planned |

## License

MIT

---

**Authorized testing and learning only.** Do not use against systems you do not have permission to test.
