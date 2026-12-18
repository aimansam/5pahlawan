# 5 Pahlawan vs Sliver

Red team toolkit comparison — where each one leads, where it lags, and what the trade-offs mean for an operator.

| Metric | Value |
|--------|-------|
| Pahlawan warriors | **5** |
| Badang implant size | **~623 KB** |
| Sliver implant size | **~12 MB** |

---

## Head-to-Head

| Feature | 5 Pahlawan | Sliver | Edge |
|---------|-----------|--------|------|
| Language | Rust (all 5 projects) | Go (server + implant) | **5P** |
| Implant size | ~623 KB (badang-cli.exe) | ~10–15 MB (Go binary bloat) | **5P** |
| Target OS | Windows only | Windows, Linux, macOS | **SLV** |
| C2 protocols | HTTPS, DNS, SMB | mTLS, WireGuard, HTTPS, DNS | TIE |
| Wire crypto | RC4 with shared key | Per-binary asymmetric keys (age + mTLS) | **SLV** |
| API resolution | Dynamic (LoadLibrary + GetProcAddress), clean IAT | Standard Go imports, large IAT | **5P** |
| String obfuscation | 8-byte XOR at compile time, runtime decrypt | Garble (Go obfuscator, optional) | **5P** |
| Syscall evasion | Direct + indirect (Hell's Gate / Halo's Gate) | None — standard Go runtime | **5P** |
| ETW / AMSI bypass | Built-in (NtTraceEvent, AmsiScanBuffer patch) | None built-in (via BOF extensions) | **5P** |
| Anti-sandbox | 5 checks (timing, procs, disk, user, RAM) | None built-in | **5P** |
| Anti-debug | 5 checks (direct PEB read, debug port/flags, ThreadHideFromDebugger, timing) | None built-in | **5P** |
| Anti-VM | 3 checks (CPUID, registry, MAC prefix) | None built-in | **5P** |
| Sleep obfuscation | Built-in (encrypt memory during sleep) | None | **5P** |
| Stack spoofing | Built-in (fake call frames) | None | **5P** |
| Injection techniques | 8 (CRT, APC, hijack, early bird, section, callback, stomp, hollowing) | 3 (remote thread, process hollowing, sRDI) | **5P** |
| Persistence | 6 methods (registry, schtask, WMI, DLL hijack, COM, service) | None built-in | **5P** |
| Post-exploitation | 9 modules (LSASS, SAM, token, PsExec, WMI, WinRM, exfil, SOCKS, portfwd) | Extensive (sideload .NET, BOF, pivots, screenshots, keystroke, registry) | TIE |
| Extensions | None — all built-in | BOFs (COFF), .NET assemblies, Armory marketplace | **SLV** |
| Phishing / delivery | Kasturi: campaigns, 7 stager formats, tracking, page cloner | None — bring your own (GoPhish, etc.) | **5P** |
| AV testing | Tuah: ClamAV + YARA + Defender in Docker sandbox | None | **5P** |
| Recon | Lekir (planned): subdomain, email, tech, ports, breach | None | TIE |
| Multiplayer | Single operator | Multi-operator with per-user auth | **SLV** |
| Operator interface | Web UI + CLI (Jebat), Web UI (Kasturi) | CLI + GUI (community), gRPC API | TIE |
| Community | Private / solo project | 12.5K stars, 1.7K forks, 200+ contributors | **SLV** |
| License | MIT | GPL-3.0 | TIE |

---

## Where 5 Pahlawan Leads

### Evasion Depth

12 anti-analysis checks, indirect syscalls, ETW/AMSI patching, sleep obfuscation, stack spoofing — all compiled in. Sliver relies on external BOFs for most of this.

### Implant Footprint

623 KB with dynamic API resolution and a clean import table. Go's runtime and static linking inflate Sliver implants to 10–15 MB with a large, signaturable IAT.

### Full Kill Chain

Five integrated tools from recon to control. Kasturi handles phishing, Tuah handles AV testing — both absent from Sliver, which needs GoPhish or manual work.

### Injection Arsenal

8 injection techniques with PPID spoofing. Sliver offers 3 (remote thread, hollowing, sRDI). More techniques mean more options when EDR blocks a specific pattern.

---

## Where Sliver Leads

### Cross-Platform

Implants run on Windows, Linux, and macOS. 5 Pahlawan targets Windows only — if the target is Linux or Mac, Sliver is the choice.

### Extensibility

BOF/COFF loader, .NET assembly execution, and the Armory extension marketplace. 5 Pahlawan has everything built-in — powerful but not pluggable.

### Team Operations

Multi-operator support with per-user authentication and gRPC API. 5 Pahlawan is single-operator — fine for solo work, limiting for team engagements.

### Crypto Model

Per-binary asymmetric keys mean compromising one implant doesn't expose the others. 5 Pahlawan uses a shared RC4 key across all implants on a listener.

---

## Architecture Comparison

### 5 Pahlawan

```
Lekir   → recon
Badang  → implant + builder
Tuah    → AV sandbox
Kasturi → phishing
Jebat   → C2 server
```

5 separate Rust binaries, each with its own SQLite DB, React web UI, and TOML config. Siblings in a workspace — integrated but independently deployable.

### Sliver

```
Server  → C2 + builder
Client  → operator CLI
Implant → beacon/session
```

One Go monolith. The server compiles implants on-demand (requires Go toolchain on the server). gRPC links server and client. External tools fill the gaps (GoPhish, Mythic, Covenant).

---

## Bottom Line

**5 Pahlawan** is a purpose-built Windows red team toolkit with deep evasion, a small footprint, and an integrated kill chain from phishing to post-exploitation. It trades cross-platform support and community ecosystem for stealth and operational completeness.

**Sliver** is a mature, community-backed C2 framework with cross-platform implants, a plugin ecosystem, and team support. It trades evasion depth and implant size for breadth, extensibility, and battle-tested reliability.

They're complementary, not competing. Use 5 Pahlawan when the target is Windows, detection matters, and you need end-to-end delivery. Use Sliver when you need Linux/Mac implants, team coordination, or BOF extensibility.

---

*Comparison based on 5 Pahlawan (Dec 2026) and Sliver v1.5 (BishopFox). Facts reflect public documentation and source code.*
