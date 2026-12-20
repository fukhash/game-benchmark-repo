# Survivor Lab — baseline 0.2

Headless survivor-like simulation in pure Lua (Lua 5.1 and 5.4 syntax compatible, no external libraries). Run from the `survivor-lab` folder.

```sh
lua main.lua 42
lua tests/run.lua
lua5.1 tests/run.lua
luajit tests/run.lua
```

The optional argument to `main.lua` is a deterministic seed. The CLI uses an automatic circular movement policy and automatic upgrades. A run ends at defeat or at 600 simulated seconds. Victory requires defeating the Boss, which spawns at 540 seconds, and surviving to the end. A timeout means the player survived but did not defeat the Boss.

## Implemented systems

This baseline contains tickets 1 to 4 of the v0.2 spec:

- Deterministic core: stateful random generator, event bus, fixed tick order.
- Shared modifier calculation for player, weapon and enemy stats.
- Weapon system with **Bolt** (projectile) and **Blast** (area).
- Status effects: **Poison**, **Burn**, **Slow**, **Vulnerability**, with enemy resistance.

Not in this baseline (reserved work): **Venom** and **Arc** weapons, enemy archetypes and Boss phases, expanded progression, save/load.

## Repository structure

```
survivor-lab/
├── main.lua                 sample controller and CLI
├── README.md
├── game/
│   ├── config.lua           balance values: run, player, weapons, enemy, status, event limit
│   ├── rng.lua              seeded random generator with visible state
│   ├── events.lua           event bus: on, off, emit, nested queue, overflow guard
│   ├── modifiers.lua        one shared modifier calculation
│   ├── player.lua           player state, stats, movement, damage taken
│   ├── weapons.lua          weapon instances, cooldown, targeting, weapon kinds
│   ├── status_effects.lua   status effect rules, resistance, periodic damage
│   ├── combat.lua           weapon firing glue, damage to enemies, deaths and rewards
│   ├── enemies.lua          spawn and enemy behavior
│   ├── progression.lua      XP, levels and the four basic upgrades
│   └── simulation.lua       run state and tick orchestration
└── tests/
    └── run.lua              test suite (37 tests)
```

## Module responsibilities and dependencies

- `config` has no dependencies. Every simulation deep-copies it, so changing one run never changes another.
- `rng` has no dependencies. `rng.new(seed)` returns a callable table with a `state` field. `rng.get_state(r)` and `rng.set_state(r, state)` read and write it.
- `events` has no dependencies. See "Event processing" below.
- `modifiers` has no dependencies. Used by `player`, `weapons`, `status_effects`, `combat` and `enemies`.
- `player` depends on `modifiers`.
- `weapons` depends on `modifiers`, `events`, `player`.
- `status_effects` depends on `modifiers`, `events`.
- `combat` depends on `events`, `progression`, `weapons`, `modifiers`.
- `enemies` depends on `modifiers`, `player`.
- `progression` depends on `events`.
- `simulation` depends on all of the above and only coordinates them.

## Tick order

`sim.step(s, dx, dy)` does these steps in order. A run in a terminal state does nothing.

1. Add `dt` to time.
2. Move the player.
3. Expire temporary player modifiers.
4. Spawn a normal enemy when the spawn timer is due; spawn the Boss at 540 seconds.
5. Update status effects: periodic damage, expiry.
6. Fire owned weapons in acquisition order.
7. Let living enemies act.
8. Remove dead enemies, count kills, give XP, run level-ups.
9. Set the end state: `defeat`, `victory` or `timeout`.

All loops over enemies, weapons, status effects and modifiers use array or list order. Gameplay never uses `pairs()`.

## Game mechanics

- The arena is a square from -30 to 30. The player moves up to speed × dt per step, clamped to the arena.
- The player starts with Bolt. All owned weapons fire automatically.
- Enemies chase the player and hit in melee when close, on a one-second cooldown. Damage to the player is `max(1, damage - armor)`.
- XP from kills raises the level. Each level picks an upgrade with the deterministic chooser (`sim.new(seed, choose)` accepts your own). The health upgrade adds 15 to base max health, then heals 25 and caps current health at the calculated max health (modifiers included).
- The Boss spawns once at 540 seconds.

## Weapon rules

- A weapon instance holds its name, kind, damage, interval, range, radius, its own cooldown `timer`, and its own modifier set.
- Each tick the timer falls by `dt` and stops at 0. A weapon fires only when the timer is 0 and a living enemy is in range.
- Target: the nearest living enemy in range. A tie picks the lowest enemy id.
- Damage: weapon damage plus the calculated player damage stat, passed through the weapon's `damage` modifiers, then the target's `damage_taken` modifiers.
- Cooldown after firing: `interval / (1 + calculated haste)`, passed through the weapon's `cooldown` modifiers.
- **Bolt** (projectile): damages only its target.
- **Blast** (area): damages the target and every living enemy within the blast radius of the target (radius boundary included).

## Modifier rules

All stats use `modifiers.value(base, set, stat, ctx)` in this order:

1. Start with the base value.
2. Add all `flat` modifiers.
3. Add the sum of `add_pct` modifiers times the base (0.5 adds half the base).
4. Multiply by each `mul` modifier in list order (2 doubles, 0.5 halves).
5. Clamp to a minimum of 0.

A modifier has `stat`, `kind` (`flat`, `add_pct`, `mul`), `value`, an optional `condition` function (active only while it returns true) and an optional `expires_at` time. Temporary modifiers are removed when `time >= expires_at`. Any modifier can be removed by its returned reference.

Player stats: `damage` (base `damage_bonus`), `haste`, `armor`, `speed`, `max_hp`. The old player fields are the base values and stay writable.

## Status effect rules

Effects on an enemy process in the fixed order **Poison**, **Burn**, **Slow**, **Vulnerability**.

- Applying an effect with resistance 0 fails. Otherwise it adds one stack up to `max_stacks`, sets the duration to `duration × resistance`, and resets the effect age and tick timer.
- All stacks of one effect on one enemy share one duration and expire together.
- **Poison** and **Burn** are periodic damage. Damage lands each time the effect age reaches the next multiple of `tick_interval`. Damage is `damage_per_stack × stacks × resistance`. A tick at exactly the full duration lands before the effect expires.
- **Slow** lowers enemy speed; **Vulnerability** raises damage taken. Both are temporary modifiers on the enemy (`add_pct` of `-amount × stacks` on speed, `+amount × stacks` on `damage_taken`), removed when the effect expires.
- Resistance is a multiplier from 0 to 1 per effect type; it scales duration and periodic damage. Missing `statuses`, `mods` or `resist` fields behave as no effects, no modifiers and no resistance.
- Effect values live in `config.status`.

## Event processing

- `events.on(bus, name, fn)` adds a handler and returns it. `events.off(bus, name, fn)` removes it and returns true if removed.
- A top-level `events.emit(bus, name, data)` runs handlers at once, before it returns.
- An emit made inside a handler goes into a FIFO queue. The queue drains after the current handler finishes, in the same call, in FIFO order.
- One drain processes at most `limit` events (config `event_limit`, default 1000). When the limit is reached, the bus drops the rest of the queue and sets `bus.overflow = true`.
- Handlers run on a snapshot of the listener list, so removing a handler during a drain is safe.

Event types and payloads:

| Event | Payload | When |
| ----- | ------- | ---- |
| `shot` | target id | a weapon fires |
| `weapon_fired` | `{weapon, target}` | a weapon fires |
| `kill` | enemy id | an enemy is removed dead |
| `upgrade` | upgrade choice | an upgrade is applied |
| `level` | new level | the player levels up |
| `status_applied` | `{enemy, effect, stacks}` | a status effect is applied or refreshed |
| `status_expired` | `{enemy, effect}` | a status effect expires |

## Testing

Run from the `survivor-lab` folder:

```sh
lua tests/run.lua
```

The suite keeps the 9 original tests unchanged and adds 28 tests for the RNG state, event removal, nested event order, the event loop guard, full-state determinism, state isolation, modifier order, conditions, removal and expiry, player stats, weapon independence, cooldowns, targeting, Bolt and Blast damage, damage order, acquisition order, and status stacking, refresh, Poison and Burn ticks, expiry with large steps, modifiers, resistance, processing order, integration in a step, dead enemies not acting, temporary weapon modifier expiry, and the health upgrade with modifiers.

Tested with Lua 5.1, Lua 5.5.1 and LuaJIT 2.1. Lua 5.4 was not installed on the development machine.

## Known limitations

- Only Bolt and Blast exist. Venom and Arc are not implemented.
- All enemies are one standard type. Boss phases, enemy archetypes, expanded progression and save/load are not implemented.
- Balance is preliminary.
