# Tribes — Architecture Guide

Authoritative reference for active project structure, key architectural decisions, and extension patterns. Update this when the structure changes.

---

## Active vs Experimental Code

| Path | Status | Notes |
|---|---|---|
| `src/core/` | **Active** | Core game logic — zero Godot node dependencies |
| `src/data/` | **Active** | CardData model, CardRegistry autoload, StarterDeck |
| `src/effects/` | **Active** | Composable card effect subclasses |
| `src/ui/` | **Active** | All Godot scenes and UI scripts |
| `src/ui/animations/` | **Active** | AnimationQueue — always use, never animate directly |
| `tests/` | **Active** | GUT test suite — run before every merge |
| `ios/` | **Active** | Fastlane config for iOS CI/CD |
| `.github/workflows/` | **Active** | CI pipelines |

**Rule:** Nothing experimental lives on `main`. Use feature branches. Delete dead code; don't comment it out.

---

## Directory Structure

```
src/
├── core/              Pure GDScript — no Godot node imports, all unit-testable
│   ├── GameState.gd         Coordinator: holds state slices, emits all signals
│   ├── PlayerState.gd       Per-player data slice
│   ├── BoardState.gd        Board rows and slot management
│   ├── ResourceState.gd     Resource amount + named regen modifiers
│   ├── PhaseState.gd        Game phase tracking
│   ├── ActiveEffect.gd      Runtime status effect instance (duration, DoT, strength)
│   ├── BoardUnit.gd         Card on board with live stats and auto-attack timer
│   ├── ResourceSystem.gd    Static: regen tick, spend, refund, synergy discount
│   ├── DeckSystem.gd        Static: seeded shuffle, draw, deck setup
│   ├── CombatSystem.gd      Static: damage, healing, unit attacks, effect ticks
│   ├── CardSystem.gd        Static: full card-play pipeline
│   └── EffectSystem.gd      Static: effect resolution and target calculation
├── data/
│   ├── CardData.gd          Immutable card Resource class (@export fields for .tres)
│   ├── CardEffect.gd        Base effect class — always subclass, never instantiate
│   ├── CardRegistry.gd      Autoload: card lookup by ID from src/data/cards/
│   ├── StarterDeck.gd       20-card starter deck constructed in code
│   └── cards/               Individual card .tres files (add new cards here)
├── effects/
│   ├── DamageEffect.gd
│   ├── HealEffect.gd
│   ├── BuffEffect.gd
│   ├── DrawEffect.gd
│   ├── ResourceEffect.gd
│   ├── StatusEffect.gd
│   └── SummonEffect.gd
└── ui/
    ├── MainMenu.tscn / .gd
    ├── GameScene.tscn / .gd    Root game scene; owns GameState, runs _process loop
    ├── animations/
    │   └── AnimationQueue.gd   All animations serialized through here
    └── components/
        ├── CardView.tscn / .gd       Single card with drag-and-drop
        ├── HandView.tscn / .gd       Fan layout for a player's hand
        ├── ResourceMeter.tscn / .gd  Animated resource fill bar
        ├── BoardZone.tscn / .gd      5-slot board row
        └── PlayerFrame.tscn / .gd    HP bar + resource meter HUD element
```

---

## Key Architectural Decisions

### 1. State Is Sliced, Not Monolithic
**Decision:** `GameState` is a coordinator that holds references to `PlayerState[2]`, `BoardState`, and `PhaseState`. It emits signals. It holds no data fields itself.

**Why:** Warchief's codebase grew a 1,200-line `GameState` god object that made state reasoning difficult and prevented independent testing. Sliced state means each slice is independently serializable and testable.

**How to apply:** Never add data fields to `GameState`. If you need new state, create a new `XxxState` class in `src/core/`.

### 2. Systems Are Static Utility Classes
**Decision:** `ResourceSystem`, `CombatSystem`, `CardSystem`, `DeckSystem`, `EffectSystem` have only static methods. They receive `GameState` as a parameter.

**Why:** Borrowed from Warchief's `CombatSystem._()` private-constructor pattern. Separates behaviour from state ownership. Any system is unit-testable without spawning a scene.

**How to apply:** System methods look like `static func do_thing(state: GameState, ...) -> void`. Never store state on a system class.

### 3. AnimationQueue Is Mandatory
**Decision:** All animations go through `AnimationQueue`. Never call `.play()`, `.tween_property()`, or `await` directly on a visual outside an animation callable.

**Why:** Concurrent animations fight each other. A card play triggering 3 effects, each starting tweens simultaneously, looks broken. The queue guarantees serial playback.

**How to apply:** `GameScene._process()` signal handlers push callables to `anim_queue`. The queue runs them serially.

### 4. Seeded RNG Everywhere
**Decision:** All random operations use `GameState._rng`, seeded at `initialize()` and stored as `match_seed`.

**Why:** Determinism is required for networking (both devices produce identical shuffles from the same seed), replays, and debugging.

**How to apply:** Never use `randf()`, `randi()`, or `RandomNumberGenerator.new()` in game logic. Always use `state._rng`.

### 5. `# Reason:` Comment Convention
**Decision:** Non-obvious architectural choices carry an inline `# Reason: ...` comment at the specific code site.

**Why:** Borrowed from Warchief's unusually clear inline docs. Future maintainers understand the tradeoff without git blame archaeology.

---

## How to Add a New Card

1. In Godot editor: **File → New Resource → CardData** (or duplicate an existing `.tres`).
2. Save to `res://src/data/cards/my_card_name.tres`.
3. Set `id`, `display_name`, `description`, `resource_cost`, `card_type`, `play_zone`.
4. For units: set `attack` and `health`.
5. For effects: click the `effects` array, add sub-resources of the appropriate effect subclass.
6. Optionally set `synergizes_with` (list of card IDs this card chains with).
7. `CardRegistry` picks it up on next launch — **zero code changes required**.

---

## How to Add a New Effect Type

1. Create `src/effects/MyEffect.gd` extending `CardEffect`.
2. Declare `@export` fields for effect parameters.
3. Override `resolve(state, owner_id, source)`.
4. Use `EffectSystem.get_targets()` for targeting, `CombatSystem` for damage/healing.
5. Emit `state.effect_resolved.emit(self, source, targets)` at the end.
6. Add the new effect as a sub-resource on any `CardData` — no registration needed.

---

## How to Run Tests

First, add GUT as a submodule (one-time):
```bash
git submodule add https://github.com/bitwes/Gut.git addons/gut
```

Then run tests headlessly on macOS or Linux:
```bash
godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://tests/ -gexit -glog=2
```

Tests also run automatically on every push via `.github/workflows/test.yml`.

---

## How to Trigger an iOS Build

iOS builds require macOS (Apple's hard requirement — not negotiable).

**Local (macOS only):**
```bash
godot --export-release "iOS" ios/Tribes.xcodeproj
cd ios && bundle exec fastlane ios beta
```

**CI (from any machine):** push a version tag:
```bash
git tag v0.1.0
git push origin v0.1.0
```

GitHub Actions `macos-latest` runner handles Xcode and fastlane automatically. Linux developers never need Xcode locally.

---

## Two-Device Multiplayer (Phase 5 — Not Yet Implemented)

When ready:
- `GameState.to_dict()` is the serialization entry point.
- Express all player actions as commands: `(player_id, card_id, zone_id)`.
- Both devices replay from the same `match_seed` + command log.
- Use Godot's `ENetMultiplayerPeer` or a Colyseus WebSocket server for transport.
- **Never sync UI state** — only sync `GameState` commands.
