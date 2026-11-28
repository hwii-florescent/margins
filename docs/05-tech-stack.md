# 05 · Engine, Tech Stack & Design Package

> **Provisional recommendation: Godot 4 (latest stable 4.x), GDScript-first, Steam for online.**
> Unity 6 is effectively tied on paper and is the fallback. Both depend on **who's on the team**; see [Open Questions](07-open-questions.md). We confirm the pick with a one-week tech spike before committing.

## Assumptions behind the pick
- Small indie team (1–5 people), starting fresh
- PC (Steam) + Steam Deck first; consoles are a *later* port
- Stylized, non-photoreal 3D look (no need for photoreal features)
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
1. **Draw → object:** a stroke drawn with a gamepad and a mouse becomes a mesh with collision that players can stand on, in under 2 days of work.
2. **Two players, two inputs:** local split-screen with two gamepads (and gamepad + M+K), plus a basic online session where both players see the same stroke appear.
3. **Style swap:** one scene rendered with two different StyleProfiles (crayon vs. ballpoint), switched at runtime.

If any spike is painful in Godot, switch to Unity before writing more code.

---

## Architecture sketch (Godot)

```
res://
├── core/            # boot, save, settings, scene loader, net session
├── players/         # Player scene, motor, input routing, revive
├── tools/
│   ├── pen/         # stroke capture → recognizer → spawner
│   └── words/       # WordDef resources, Wordable component, modifiers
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

### The Pen: stroke pipeline
1. **Capture** points as the player aims or traces on a drawable surface (projected onto the surface).
2. **Resample and smooth** to a fixed point count.
3. **Recognize** the shape with a lightweight template recognizer from the "$-family" of gesture recognizers ($1 / $P / $Q): line, loop, zigzag, arc, squiggle. On gamepad, snapping/stencil assist picks the closest template.
4. **Spawn** the object:
   - mesh: extruded ribbon/tube with the chapter's stroke material (crayon, tape, ink...)
   - collision: capsule chain or convex pieces
   - physics: rigid / static / rope (joint chain) depending on the shape
5. **Budget:** an ink cost per stroke and a max number of live strokes. Old strokes fade.

### The Words: property modifier system
- `WordDef` (resource): id, kid spelling, icon, voice line, tags, effect.
- `Wordable` (component on any object): which tags it accepts, plus hooks for how each effect is applied.
- Effects are **modifiers on a property stack** (scale, mass, bounce, gravity, AI state, time scale). They can be applied, stacked and **cleanly reverted** when a word expires or is replaced. This is what makes combos systemic instead of scripted.
- Data-driven: designers add new words without writing new code, wherever possible.

### Rendering: the style system
- A **`StyleProfile`** resource per chapter: toon ramp, outline width/color/jitter, line-boil fps, material texture set, post-process material, color LUT, character animation step rate.
- Applied through **global shader parameters** plus per-material overrides. Two profiles can be **blended** for chapter transitions and the Blank effect.
- The palette tokens in [`design/palettes.json`](../design/palettes.json) are imported to generate LUTs and UI themes, so there's one source of truth for color.

### Online co-op
- **Topology:** two players, **host-authoritative** (one player hosts, no dedicated servers needed).
- **Transports:** ENet for LAN and development; **Steam networking via GodotSteam** for release (lobbies, invites, NAT traversal, the Buddy Pass flow).
- **What gets synced:**
  - Strokes as **compressed point lists + seed**. Each client rebuilds the mesh locally, so it's cheap and deterministic.
  - Words as `(target id, word id, time)` events.
  - Physics simulated on the host; clients interpolate. Each player predicts their own movement locally.
- **Remote Play Together** support comes free for local-only friends.

### Other systems
| System | Plan |
|---|---|
| Save | Checkpoint per section + collectibles + duel scoreboard. In online play, the host's save is canonical and the guest keeps a mirror. |
| Loading | Chapters split into sections, with background threaded loading at transition points (page turns hide loads). |
| Dialogue | Evaluate **Dialogic 2** (GDScript-native) vs **Yarn Spinner for Godot** (needs C#) in the prototype. Requirements: branching barks, voice line hooks and localization. |
| Localization | String tables from day one, including **word tiles** (kid-misspellings must be localized creatively, not translated literally!) |
| Testing | GUT or gdUnit4 for unit tests on the word/modifier system and recognizer |
| CI | GitHub Actions: headless Godot export for Windows/Linux on each merge to `main` |
| Analytics (playtests) | Local event logs: deaths, stuck time per puzzle, stroke/word usage, duel results |

### Languages
- **GDScript** for gameplay (fastest iteration, first-class in the editor).
- **C++ GDExtension** only for proven hot spots (e.g. stroke mesh generation) if profiling says so.
- Avoid C# unless the team strongly prefers it (it adds a .NET dependency).

---

## The design package (tools & pipeline)

| Category | Recommended | Alternatives | Notes |
|---|---|---|---|
| **Engine** | Godot 4.x | Unity 6, Unreal 5 | See above |
| **3D modeling / rigging / animation** | Blender | Maya | Free; one shared base rig for both characters |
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
- `.gitattributes` with LFS patterns **before** the first binary asset is committed.
- Large source art (`.blend`, `.kra`, `.psd`) in `art-source/`, engine-ready exports in the project folder.
- Naming: `snake_case` files, `PascalCase` scene roots, chapter prefixes (`ch1_`, `ch2_`...).
