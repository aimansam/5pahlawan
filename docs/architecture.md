# Architecture

How the five warriors connect, what runs where, and what flows between them.

---

## Deployment Map

```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│  ATTACKER MACHINE (Linux/macOS/Windows)                         │
│                                                                 │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐               │
│  │   LEKIR    │  │  KASTURI   │  │   JEBAT    │               │
│  │   recon    │─►│  phishing  │  │  C2 server │               │
│  │            │  │            │  │            │               │
│  │ :8080 web  │  │ :8080 web  │  │ :9090 API  │               │
│  └────────────┘  └─────┬──────┘  └──────┬─────┘               │
│                        │                │ :4443 HTTPS          │
│  ┌─────────────────────┴────────────────┘ :5353 DNS            │
│  │  BADANG (builder side)                 :445  SMB            │
│  │  generate, encrypt, package                                 │
│  └────────┬──────────────────────────┬─────────────────────┐   │
│           │                          │                     │   │
│           │               ┌──────────▼─────────┐           │   │
│           │               │  TUAH (sandbox)    │           │   │
│           │               │  Docker container  │           │   │
│           │               │  Wine + ClamAV     │           │   │
│           │               │  YARA + Defender   │──────────►│   │
│           │               │  inspect + verify  │  Jebat    │   │
│           │               └────────────────────┘  API      │   │
│           │                                                │   │
└───────────┼────────────────────────────────────────────────┼───┘
            │  delivers payload          commands            │
            │  (email/USB/web)           (HTTPS/DNS/SMB)     │
            ▼                                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│  TARGET MACHINE (Windows)                                       │
│                                                                 │
│  ┌──────────────────────────────────────────────────────┐      │
│  │                BADANG (implant side)                   │      │
│  │                                                       │      │
│  │  loader → evasion → inject → persist → comms → postex │      │
│  │                                                       │      │
│  └──────────────────────────────────────────────────────┘      │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## Per-Warrior Architecture

### Badang (Implant)

Dual role — the CLI runs on the attacker machine to build payloads, the compiled binary runs on the target.

```
Attacker side (badang-cli):
  generate → encrypt → package → output binary

Target side (badang.exe):
  loader ──► evasion ──► injection ──► persistence
                                           │
                                      comms (beacon)
                                           │
                                      post-ex modules
```

| Component | What |
|-----------|------|
| Payload | 6 types: nop, exec, messagebox, reverse_tcp, bind_tcp, stager |
| Encryption | XOR (single/multi-byte) or RC4 with decryption stub |
| Packaging | 4 output formats: Exe, Dll, Ps1, CSharp |
| Loader | Anti-sandbox (5), anti-debug (5), anti-VM (3) checks |
| Evasion | ETW patch, AMSI bypass, indirect syscalls, sleep obfuscation, stack spoofing |
| Injection | 8 techniques: CRT, APC, hijack, early bird, section map, callback, stomp, hollowing |
| Persistence | 6 methods: registry, schtask, WMI, DLL hijack, COM, service |
| Comms | HTTPS/DNS/SMB channels, RC4 wire protocol, configurable jitter |
| Post-ex | 9 modules: LSASS, SAM, token, PsExec, WMI, WinRM, exfil, SOCKS, portfwd |

### Jebat (C2)

```
jebat-panglima/
├── server/          Rust backend (axum)
│   ├── listeners/     HTTPS + DNS + SMB protocol handlers
│   ├── protocol/      Badang wire protocol (binary LE, RC4)
│   ├── core/          Implant registry, task queue, event bus
│   ├── api/           REST API for operator UI
│   └── storage/       SQLite + filesystem loot store
├── web/             React operator dashboard
│   ├── Dashboard      Active implants, events, listener status
│   ├── Interact       Per-implant shell (xterm.js)
│   ├── Tasks          Global task queue
│   ├── Files          Loot browser
│   └── Builder        Implant config generator
└── cli/             Operator REPL (alternative to web UI)
```

**Wire protocol** (must match Badang byte-for-byte):
```
Checkin (0x01):  [16B agent_id][hostname, OS, user, IP as null-terminated strings]
Task List (0x02): [4B count][for each: [1B task_type][4B data_len][data]]
Result (0x03):   [16B agent_id][1B task_type][1B success][4B data_len][data]
```

All messages RC4-encrypted with a shared key.

### Tuah (Sandbox)

```
tuah-bendahara/
├── src/
│   ├── inspect.rs     Classify binaries: PE/DLL/shellcode/scripts/delivery
│   ├── sandbox.rs     Docker lifecycle: scan, scan-dir, run, run-dll, check
│   ├── scanner.rs     3-engine result types
│   ├── jebat.rs       API client for checkin verification
│   └── report.rs      Test + inspect reports
└── sandbox/
    ├── Dockerfile     Multi-stage: loadlibrary build + Wine/ClamAV/YARA/Defender
    └── entrypoint.sh  Container-side scan/execute dispatcher
```

**Sandbox image** (multi-stage Docker build):
```
Stage 1 (build):
  debian:bookworm-slim
  → build loadlibrary (Tavis Ormandy's PE loader for mpengine.dll)
  → download Defender definitions from Microsoft CDN

Stage 2 (runtime):
  debian:bookworm-slim + Wine + ClamAV + YARA
  → copy mpclient + mpengine.dll + VDM signature files
  → 3 AV engines ready to scan
```

### Kasturi (Phishing)

```
kasturi-laksamana/
├── server/          Rust backend (axum)
│   ├── campaigns/     Campaign engine (create, schedule, drip, execute)
│   ├── templates/     Tera email rendering + preset library
│   ├── smtp/          lettre SMTP sender + domain rotation
│   ├── payloads/      7 delivery formats (HTA, LNK, VBS, macro, ISO, smuggle, OneNote)
│   ├── cloner/        Page fetch + rewrite + credential capture
│   ├── tracking/      Pixel (open), redirect (click), download tracking
│   ├── domains/       SPF/DKIM/DMARC DNS health checker
│   └── api/           REST API + WebSocket events
└── web/             React operator dashboard
    ├── Campaigns      Campaign list + create wizard
    ├── Templates      Email editor + preview
    ├── Payloads       Payload generator UI
    ├── Cloner         URL clone → preview → host
    ├── Results        Per-campaign stats + timeline
    └── Domains        Sending domain management
```

**Tracking flow:**
```
Email sent → pixel token embedded
  │
  ├─ target opens email → GET /t/:token → 1x1 PNG returned, "opened" logged
  ├─ target clicks link → GET /r/:token → redirect, "clicked" logged
  └─ target downloads   → GET /d/:token → payload served, "downloaded" logged
```

### Lekir (Recon) — Planned

```
lekir-peninjau/
├── core/
│   ├── domains/       Subdomain enum, DNS, WHOIS, cert transparency
│   ├── people/        Email harvest, social profiles, breach lookup
│   ├── infra/         Port scan, service fingerprint, tech stack, cloud
│   └── passive/       Shodan, Censys, Wayback Machine
└── report/            JSON + HTML output, feed to Kasturi/Jebat
```

---

## Data Flow Between Warriors

| From | To | What flows | How |
|------|----|-----------|-----|
| Lekir → Kasturi | Target email list | JSON export / API feed |
| Lekir → Jebat | Infrastructure map | JSON export |
| Badang → Tuah | Compiled binary (.exe/.dll) | File path |
| Badang → Kasturi | Stager binary | File path (payload packager wraps it) |
| Tuah → Jebat | Checkin verification | REST API (login, list implants, queue task) |
| Kasturi → Target | Phishing email + payload | SMTP + HTTP (tracking/download endpoints) |
| Target → Jebat | Beacon checkin + results | HTTPS/DNS/SMB (RC4 wire protocol) |
| Jebat → Target | Task queue | HTTPS/DNS/SMB (RC4 wire protocol) |

---

## Shared Patterns

All warriors follow these conventions:

| Pattern | Implementation |
|---------|---------------|
| Language | Rust everywhere — same ecosystem, same dependencies |
| Config | TOML files (`<warrior>.toml`) |
| Auth | JWT tokens (Jebat, Kasturi) |
| Events | tokio broadcast channel → WebSocket push |
| Database | SQLite (rusqlite) — zero-config, single file |
| Frontend | React + TypeScript + Vite |
| Containers | Docker + docker-compose |
| Safety | Dry-run by default, explicit `--execute --confirm` for live ops |

Badang-specific (target-side):

| Pattern | Implementation |
|---------|---------------|
| String obfuscation | Multi-byte XOR at compile, decrypt at runtime |
| API resolution | Dynamic via GetModuleHandleA + GetProcAddress |
| IAT hygiene | Only bootstrap functions visible in import table |
| Syscalls | Direct (SSN) + indirect (Hell's Gate / Halo's Gate) |
| PE metadata | Version info, manifest, icon — look like a normal app |

---

*All tools are for authorized security research and red team operations only.*
