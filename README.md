<p align="center">
  <img src="assets/BloodTest.svg" alt="BloodTest Logo" width="128">
</p>

<h1 align="center">bloodtest</h1>

<p align="center">
  <strong>Local coding-agent session browser, frustration &amp; tool-thrash detector, and shared MCP memory server — built in <a href="https://github.com/anomalyco/blood">Blood</a>.</strong>
</p>

<p align="center">
  Single native binary · ~1 GB/s zero-copy <code>std.json.Cursor</code> JSONL parsing · <code>bsqlite</code> FTS5 search · Live Web UI · macOS Metal Desktop App &amp; Widget · MCP Server
</p>

---

## Why BloodTest?

Coding agents (`omp`, Claude Code, Codex) write hundreds of megabytes of local `.jsonl` session traces. Finding **where you had to push back** or **where an agent silently burned tokens retrying failing tools** usually means grepping giant logs by hand.

**BloodTest** scans your local session logs with Blood's zero-copy `std.json.Cursor` (~1 GB/s on Apple Silicon), scores every turn with an explainable linguistic + behavioral friction classifier, indexes everything in a compact rebuildable `bsqlite` FTS5 database, and lets you promote lessons straight into a durable agent memory & skills server over MCP.

---

## Interfaces (one native binary)

- **Live Web UI (`bloodtest serve`):** Workbench at `http://127.0.0.1:7337/` with an active 1.5s reactor watcher, switchable **Light Linear** and **NERV** (`Original` / `Wille` / `Modern`) themes, **Actions** view, **Sessions** trace inspector with `⌘K` search and O(1) lazy raw JSONL byte-offset reads, and **Memory & Skills** management.
- **Native macOS Metal Desktop App (`bloodtest --gui` / `BloodTest.app`):** 3-column Master–Detail native Metal app built with Blood's `ui` + `ui.app` packages, Light / NERV theme cycler (`⌘T`), live auto-sync, and 1-click rule capture.
- **Compact Desktop Widget (`bloodtest --widget`):** Draggable `392×214` macOS desktop HUD showing flagged sessions, tool errors, spend, and recent sessions.
- **macOS / iOS WidgetKit Companion (`--widget-sync` + `widget/ios/`):** Writes `~/.config/bloodtest/widget.json` for native SwiftUI Small/Medium/Large widgets.
- **Dual-Era MCP Server (`bloodtest mcp` stdio & `POST /mcp` Streamable HTTP):** Exposes `session_search`, `session_frustrations`, `session_trace`, `memory_brief`, `memory_search`, `memory_get`, `memory_put`, `method_*`, `skill_search`, `skill_get`, and `rex_context`.
- **Scriptable CLI & Rex integration (`rex/bloodtest.lua`):** Fast terminal commands and Rex command-palette pickers.

---

## Prerequisites

1. **Install [Blood](https://github.com/anomalyco/blood) (`0.0.26`):**
   ```sh
   curl -fsSL https://blood-lang.org/install.sh | sh
   export PATH="$HOME/.blood/bin:$PATH"
   ```
2. *(macOS desktop GUI)* Xcode Command Line Tools (`xcode-select --install`) for Apple Clang linking.

---

## Quick Start

```sh
git clone https://github.com/Sbrady11/bloodtest.git
cd bloodtest

# Build the native release binary
blood build --release bloodtest.main -o ./bloodtest

# Index your local agent sessions & see frustration hotspots
./bloodtest sessions index
./bloodtest sessions frustrations

# Launch the live Web UI + Streamable HTTP MCP server (auto-watches every 1.5s)
./bloodtest serve
open http://127.0.0.1:7337/

# Or package and launch the native macOS Metal desktop app (BloodTest.app)
sh scripts/bundle-app.sh
open ./BloodTest.app

# Or launch the compact desktop widget HUD
./bloodtest --widget
```

---

## Configuration (`bloodtest.json`)

Everything is 100% configurable via JSON. Resolution precedence:
1. **CLI flags** (`--config`, `--data`, `--port`, `--watch-ms`, `--dir`, `--no-config`)
2. **Environment variables** (`BLOODTEST_CONFIG`, `BLOODTEST_DIR`, `BLOODTEST_PORT`, `BLOODTEST_WATCH_MS`)
3. **Config file** (`./bloodtest.local.json` if present, else `./bloodtest.json`)
4. **Built-in defaults**

```json
{
  "data_dir": "~/.bloodtest",
  "port": 7337,
  "watch_poll_ms": 1500,
  "theme": "light",
  "session_roots": [
    { "path": "~/.omp/agent/sessions", "harness": "omp" },
    { "path": "~/.claude/projects", "harness": "claude" },
    { "path": "~/.codex/sessions", "harness": "codex" }
  ],
  "skill_dirs": [
    { "path": "~/.agents/skills", "origin": "user" }
  ],
  "frustration": {
    "medium_threshold": 0.45,
    "high_threshold": 0.70,
    "critical_threshold": 0.85,
    "active_window_secs": 180,
    "ignore_subagent_turn0": true
  },
  "widget": {
    "auto_sync": true,
    "output_path": "~/.config/bloodtest/widget.json",
    "refresh_seconds": 15
  }
}
```

> **Tip:** Copy `bloodtest.json` to `bloodtest.local.json` (gitignored) for custom paths or thresholds without modifying tracked files.

---

## Storage Architecture

Authoritative data never gets trapped inside a pre-alpha database file:

- **Skills (`SKILL.md`):** Stay on disk / git; indexed into disposable `runtime.db` with SHA-256 verification on read.
- **Memories & Methods:** Written through append-only JSONL ledgers (`memories.jsonl`, `methods.jsonl`) into `state.db` (`bsqlite` WAL + FTS5). Run `bloodtest rebuild` anytime to reconstruct `state.db` cleanly from the ledgers.
- **Sessions & Traces:** Indexed incrementally by `(path, size, mtime_ns)` into rebuildable `sessions.db` (`bsqlite` WAL + FTS5). Raw trace records are read lazily at exact byte offsets (`Fs.read_exact_at`) without copying full logs into SQLite.

---

## CLI Reference

```sh
./bloodtest --gui                    # Native macOS Metal desktop app
./bloodtest --widget                 # Compact draggable desktop widget HUD
./bloodtest --widget-sync            # Export widget.json for WidgetKit
./bloodtest serve [--port 7337]      # Live Web UI + REST API + Streamable HTTP MCP
./bloodtest mcp                      # MCP server over stdio
./bloodtest sessions index [--force] # Incremental JSONL index + frustration scoring
./bloodtest sessions bench           # Benchmark pure Blood std.json.Cursor MB/s
./bloodtest sessions list [--frustrated] [--sort recent|frustration|errors|cost]
./bloodtest sessions search "<query>"
./bloodtest sessions frustrations
./bloodtest sessions show <id>
./bloodtest index                    # Index SKILL.md directories
./bloodtest rebuild                  # Rebuild state.db from JSONL ledgers
./bloodtest bench                    # Benchmark progressive disclosure vs naive load
```

---

## Development & Tests

```sh
blood check
blood test
```

---

## Credits & Acknowledgments

- **Special thanks to Enzo** for the spark and ideation — pointing out how ridiculously fast Blood's zero-copy JSON parser is and suggesting building a local agent session & trace browser with a frustration classifier on top of it.
- Built with **[Blood (`anomalyco/blood`)](https://github.com/anomalyco/blood)** (`std.json.Cursor`, `bsqlite`, `mcp`, `http`, `ui`, `ui.app`).
- UI craft & anti-slop discipline informed by [`pbakaus/impeccable`](https://github.com/pbakaus/impeccable), [`airtaxi/frontend-slop-guard`](https://github.com/airtaxi/frontend-slop-guard), and [`LeoStehlik/no-slop-ui`](https://github.com/LeoStehlik/no-slop-ui).
- Sister project: **[BloodFlow (`Sbrady11/bloodflow`)](https://github.com/Sbrady11/bloodflow)** — GitHub Actions & PR pipeline monitor in Blood.
