# Survivor Lab — baseline 0.1
Headless survivor-like simulation in pure Lua (5.1-compatible syntax). No engine or external libraries. Run from the repository root.

```sh
lua main.lua 42
lua tests/run.lua
```
On CachyOS, install Lua if necessary (`sudo pacman -S lua`). The optional argument is a deterministic seed. The CLI uses an automatic circular movement policy and automatic upgrades; it is a simulation, not an interactive graphical game. A run ends at defeat or 600 simulated seconds. Victory requires defeating the boss, which spawns at 540 seconds, and surviving to the end. A timeout means the player survived but did not defeat the boss.

Modules: config (balance), rng (seeded randomness), events (notifications), player (movement and health), enemies (spawn and pursuit), progression (XP and upgrades), combat (targeting and damage), simulation (tick coordination). `main.lua` is a sample controller; `tests/run.lua` is the public smoke suite. No intentional benchmark defects or hidden answers are included. Balance is preliminary.
