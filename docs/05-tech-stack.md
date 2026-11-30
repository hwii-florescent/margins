# 05 · Engine, Tech Stack & Design Package

> **Decided (2026-11-28): Godot 4.7.2, GDScript, Compatibility renderer; Steam for online later.**
> The owner chose Godot after comparing it with Unity, Unreal and Three.js. The gray-box game ([08 · Prototype](08-prototype.md): the Prologue, Chapters 1–6, two Doodle Duels and LAN online) is built with it. The comparison below is kept as the record of why.

## Assumptions behind the pick
- Small indie team (1–5 people), starting fresh
- PC (Steam) + Steam Deck first; consoles are a *later* port
- **Full 3D**, third-person, with a stylized, non-photoreal look (no need for photoreal features)
- Fixed tool pairs per chapter (no freeform drawing input), which keeps the tech simple
- Budget-conscious; we want to own our toolchain

If these change (e.g. the team already knows Unreal, or there's a console-first publisher deal), the pick changes too.

## Engine comparison

Scored 1–5, weighted for the assumptions above.

| Criterion | Weight | Godot 4 | Unity 6 | Unreal 5 |
|---|---|---|---|---|
| Cost & licensing | ×3 | **5**: MIT, free forever, no royalties | 3: free under a revenue cap, then paid seats | 4: free until $1M gross per title, then 5% royalty |
| Small-team iteration speed | ×3 | **5**: tiny editor, instant play, text-based scenes | 4 | 2: heavy editor, C++ compile cycles, steep learning curve |
| Stylized 3D rendering | ×3 | 4: solid shader language and visual shaders, fewer NPR examples | **5**: URP + Shader Graph, lots of toon/NPR prior art | 3: possible, but fights a photoreal-first pipeline |
| Online co-op networking | ×3 | 3: high-level multiplayer API + GodotSteam; more DIY | 4: Netcode for GameObjects + relay/lobby services | **5**: industrial-strength replication |
| Local split-screen | ×2 | 4: SubViewports, straightforward | 4: camera viewport rects | **5**: built in |
| Ecosystem (plugins, tutorials, hiring) | ×2 | 3: growing fast | **5** | 4 |
| Long-term platform risk | ×2 | **5**: open source, can't change terms on us | 3: the 2023 pricing reversal hurt trust | 4 |
| Console path | ×1 | 2: needs a third-party porting partner | **5** | **5** |
| **Weighted total** (max 95) | | **77** | **77** | **73** |

**Reading the table:** Godot and Unity tie, and Unreal is close behind. The engines are *all* capable of making this game. The real deciders are:

- **Lean Godot (default)** if the team is new to all three, wants maximum ownership and zero licensing risk, and values fast iteration and git-friendly text scenes. Console ports later through an established porting partner.
- **Pick Unity** if anyone on the team already knows Unity/C#, or if day-one console release really matters.
- **Pick Unreal** if the team has real Unreal experience, wants a higher-fidelity look, or a publisher requires it.

### One-week tech spike (go/no-go)
Before committing, build these in the chosen engine:
1. **Two tools, networked:** the Chapter 1 pair (Crayon + Kazoo) working on a 3D physics object, the caterpillar bridge, in split-screen.
2. **Two players, two inputs:** local split-screen with two gamepads (and gamepad + M+K), plus a basic online session where the "freeze it now!" timing still feels fair.
3. **Style swap:** one scene rendered with two different StyleProfiles (crayon vs. ballpoint), switched at runtime.

If any spike is painful in Godot, switch to Unity before writing more code.

**Result so far (gray-box game):**
- **Spike 1 passed.** Both Chapter 1 tools work on 3D physics drawings in split-screen, including the caterpillar bridge and a bird that carries riders, and every later chapter's tool pair works the same way. Over LAN the host simulates and the other machine mirrors, and the full Chapter 1 plays to the goal online (`tools/run-online-test.sh`).
- **Spike 2 passed** for local and LAN play: two gamepads with join and rejoin, a keyboard fallback, and a host-authoritative LAN session on UDP port 24565. Online over Steam hasn't been tried yet.
- **Spike 3 not started.** The crayon look exists, but the style-swap system is still to come.

### Why not Three.js
We considered a browser-only Three.js prototype and rejected it. Three.js draws 3D graphics but isn't a game engine: there's no editor, physics, split-screen, online play or console path, so a prototype in it would be thrown away. Godot also exports to the web, so we still get a browser build ([08 · Prototype](08-prototype.md#in-a-browser)).

### How the prototype is built and tested
- **Godot binary:** scripts use `${GODOT:-godot}` and refuse anything but 4.7.2.stable. The editor download and the export templates were verified against the official SHA-512 before use.
- **Tests:** `tools/run-godot-tests.sh` runs each test file in its own headless Godot process with fixed 60 fps physics. A file fails on a failed assert, a runtime or parse error, a test with no asserts, or a timeout, and `--self-check` proves this. The simulation tests play every chapter and duel start to goal, with simulated controller input only. `tools/run-online-test.sh` runs a host and a client as two headless processes.
- **Builds:** `tools/export-builds.sh` produces Web (single-threaded) and macOS builds in `exports/`. `tests/e2e/web-smoke.test.cjs` boots the web build in headless Chromium.
- **Renderer:** Compatibility (OpenGL / WebGL2). It runs in browsers and with software GL, which is how the screenshots in `design/renders/prototype/` are made.

---

## Architecture sketch (Godot)

```
res://
├── core/            # boot, save, settings, scene loader, net session
├── players/         # Player scene, motor, input routing, revive
├── tools/
│   ├── core/        # Tool base class, aiming, ToolTarget component, markers
│   ├── crayon/      # one folder per tool: crayon, kazoo, tape_gun, scissors...
│   └── ...
├── style/           # StyleProfile resources, global shaders, post-process
├── chapters/
│   ├── prologue/
│   ├── ch1_crayon/  # each chapter: scenes, kit, ToolProfile, StyleProfile
│   └── ...
├── duels/           # Doodle Duel mini-games (self-contained scenes)
├── ui/              # sketchbook menus, HUD, subtitles
└── audio/           # buses / FMOD bank bindings
```

### Players & input
- One `Player` scene for both characters, with a shared **motor** (run, jump, glide, carry) and a swappable **ToolSlot** that holds the Pen or the Words.
- Per-chapter **ToolProfile** resources reskin and change the tools (tape gun, SFX, captions...) without new player code.
- **Device routing:** every input event carries a device id, and each local player listens only to its assigned device(s). Supports gamepad + gamepad, and gamepad + M+K.

### Tools & targets
Every tool works the same way under the hood, which keeps each new chapter cheap to build:

- **`Tool`** (base class): aim (LT), use (RT), a limit (e.g. max 2 crayon drawings, max 3 bubbles), cooldowns and feedback (sound, VFX, rumble). Each tool is a small script: `CrayonTool`, `KazooTool`, `TapeGunTool`, `ScissorsTool`...
- **`ToolTarget`** (component on any object): says *which* tool can affect it and what happens, e.g. `ColorInTarget` (outline → solid object), `WakeTarget` (sleeping drawing → plays its animation path; toggle to freeze), `TapeAnchor`, `CutLine`, `Punchable`, `ShadowCaster`, `SketchLine`.
- **Markers come for free:** a `ToolTarget` automatically shows the right marking (orange ▲ for Wren, blue ● for Ollie). Designers can never forget to signpost a challenge.
- **Animated drawings** (caterpillar, bird, cloud) follow **authored paths** set up in the editor, so their behavior is always predictable and easy to time.
- **Per-chapter `ToolProfile`:** says which tool each player holds in that chapter. Swapping tools (Chapter 5) is a one-line change.

### Rendering: the style system
- A **`StyleProfile`** resource per chapter: toon ramp, outline width/color/jitter, line-boil fps, material texture set, post-process material, color LUT, character animation step rate.
- Applied through **global shader parameters** plus per-material overrides. Two profiles can be **blended** for chapter transitions and the Blank effect.
- The palette tokens in [`design/palettes.json`](../design/palettes.json) are imported to generate LUTs and UI themes, so there's one source of truth for color.

### Online co-op
- **Topology:** two players, **host-authoritative** (one player hosts, no dedicated servers needed).
- **Transports:** ENet for LAN and development; **Steam networking via GodotSteam** for release (lobbies, invites, NAT traversal, the Buddy Pass flow).
- **What gets synced:**
  - Tool uses as small events: `(tool, target id, action, time)`. They're tiny and easy to keep in sync.
  - Moving drawings follow authored paths, so both screens only need the path progress (a single number).
  - Timing-critical actions (like freezing the caterpillar) get a small grace window, resolved in the players' favor.
  - Physics simulated on the host; clients interpolate. Each player predicts their own movement locally.
- **Remote Play Together** support comes free for local-only friends.

### Other systems
| System | Plan |
|---|---|
| Save | Checkpoint per section + collectibles + duel scoreboard. In online play, the host's save is canonical and the guest keeps a mirror. |
| Loading | Chapters split into sections, with background threaded loading at transition points (page turns hide loads). |
| Dialogue | Evaluate **Dialogic 2** (GDScript-native) vs **Yarn Spinner for Godot** (needs C#) in the prototype. Requirements: branching barks, voice line hooks and localization. |
| Localization | String tables from day one, including kid handwriting in the world (signs, the Rules), which needs creative localization, not literal translation |
| Testing | GUT or gdUnit4 for unit tests on tools and targets (e.g. "crayon limit of 2 fades the oldest drawing") |
| CI | GitHub Actions: headless Godot export for Windows/Linux on each merge to `main` |
| Analytics (playtests) | Local event logs: deaths, **time until first correct action per room** (are players reading the room?), tool usage per player, duel results |

### Languages
- **GDScript** for gameplay (fastest iteration, first-class in the editor).
- **C++ GDExtension** only for proven hot spots (e.g. the Blank's color-masking effect) if profiling says so.
- Avoid C# unless the team strongly prefers it (it adds a .NET dependency).

---

## The design package (tools & pipeline)

| Category | Recommended | Alternatives | Notes |
|---|---|---|---|
| **Engine** | Godot 4.x | Unity 6, Unreal 5 | See above |
| **3D modeling / rigging / animation** | Blender | Maya | Free; one shared base rig for both characters |
| **3D concept blockouts** | Blender scripted with Python (`bpy`) | — | [`tools/blender/build_scenes.py`](../tools/blender/build_scenes.py) builds and renders scenes from the palette tokens. Fast to iterate, easy to review in git. |
| **2D art / textures / concept** | Krita, Procreate (iPad) | Photoshop, Affinity | Procreate is great for authentic crayon/ink strokes |
| **Material authoring** | Material Maker, Blender texture paint | Substance 3D Painter | Material Maker is free and built with Godot |
| **Real-material capture** | Flatbed scanner (600 dpi) + phone camera | — | Scan real crayon, cardboard, notebook paper, halftone prints |
| **VFX flipbooks** | Krita animation timeline | Procreate Dreams | Hand-drawn frames for smoke, stars, dust |
| **UI/UX design** | Penpot | Figma | Penpot is open source; wireframe menus as sketchbook pages |
| **Fonts** | Google Fonts (OFL): Fredoka, Patrick Hand, Caveat, Atkinson Hyperlegible | Custom handwriting fonts later | See [Art Direction › UI](03-art-direction.md#ui--typography) |
| **Music & SFX** | Reaper + FMOD Studio | Wwise | See [Audio](04-audio.md) |
| **Narrative / script** | Markdown in this repo → Dialogic/Yarn in engine | Google Docs, Arcweave | Keep the script under version control |
| **Version control** | Git + **Git LFS** on GitHub | Perforce, Diversion | LFS for `.blend .kra .psd .wav .ogg .png .exr`; Godot's text scenes merge well |
| **Task tracking** | GitHub Projects + Issues | HacknPlan, Notion | Keep design, art and code tasks on one board |
| **Team chat** | Discord | Slack | Include a #playtest-clips channel |
| **Builds & distribution** | Steamworks (Playtest + Next Fest) | itch.io (private early builds) | Steam Playtest is great for closed co-op tests |
| **Playtest capture** | OBS + a short survey | — | Record **both** screens and **both** voices |

### Repo conventions (when the engine project lands)
- `main` is always playable; short-lived feature branches; PR review for code.
- Small concept files (a few `.blend` blockouts and renders, each under ~3 MB) and the prototype screenshots (~4 MB in total) live in plain git for now. **Git LFS is deferred until the repo has a GitHub remote**; add a `.gitattributes` with LFS patterns then, before any production art.
- Large source art (`.blend`, `.kra`, `.psd`) in `art-source/`, engine-ready exports in the project folder.
- Naming: `snake_case` files, `PascalCase` scene roots, chapter prefixes (`ch1_`, `ch2_`...).
