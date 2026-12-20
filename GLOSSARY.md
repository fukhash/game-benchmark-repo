# Survivor Lab

Headless simulation of a survivor-style game. Agents and tests use it to measure deterministic game behavior.

## Language

**Run**:
One simulation from a **seed** to an end state (victory, defeat or timeout).
_Avoid_: Game, match, session

**Tick**:
One call to `sim.step`. All state changes of a run happen in ticks.
_Avoid_: Frame, round, turn

**Seed**:
The integer that starts the random generator of a **run**. The same seed gives the same run.
_Avoid_: Random number, start value

**Save file**:
A strict JSON text that holds the full state of a **run** at a **tick** boundary.
_Avoid_: Snapshot, checkpoint file

## Combat

**Weapon**:
An owned attack that fires on its own cooldown at a valid target. The four weapons are **Bolt**, **Blast**, **Venom** and **Arc**.
_Avoid_: Attack, gun, spell

**Bolt**:
The projectile **weapon**. It hits one target. Every **run** starts with Bolt.
_Avoid_: Arrow, shot

**Blast**:
The area **weapon**. It hits the target and every **enemy** in the blast radius.

**Venom**:
The damage-over-time **weapon**. It hits the target and applies **Poison**.

**Arc**:
The chain **weapon**. It jumps from the target to nearby **enemies** that it has not hit yet.

**Enemy**:
A unit that spawns in the arena and fights the player. An enemy belongs to one **archetype**.
_Avoid_: Monster, mob, unit

**Archetype**:
The type of an **enemy**: standard, fast, tank, ranged or **Boss**.
_Avoid_: Enemy type, class

**Boss**:
The **archetype** that spawns at 540 seconds. It has three **phases**.
_Avoid_: Final enemy

**Phase**:
One of the three behavior modes of the **Boss**, each started by a health threshold.
_Avoid_: Stage

## Effects and modifiers

**Status effect**:
A timed condition on an **enemy**: **Poison**, **Burn**, **Slow** or **Vulnerability**.
_Avoid_: Debuff, ailment

**Stack**:
One copy of a **status effect** on an enemy. Stacks of one effect share one duration.
_Avoid_: Charge, layer

**Resistance**:
The value of an **archetype** for a **status effect** type. It scales duration and periodic damage. Zero means the effect cannot be applied.
_Avoid_: Immunity, tolerance

**Modifier**:
A change to a stat. A modifier is flat, additive percent, or multiplicative. It is permanent or temporary.
_Avoid_: Bonus, buff

## Progression

**Upgrade**:
A choice that the player picks on level-up. An upgrade has a max level, prerequisites, and blocked exclusive upgrades.
_Avoid_: Perk, talent, skill

**Overcharge**:
A passive **upgrade** that multiplies damage. It is exclusive with **Fortify**.

**Fortify**:
A passive **upgrade** that multiplies health. It is exclusive with **Overcharge**.

**Acquisition order**:
The order in which the player got the **weapons**. Weapons fire in this order.
_Avoid_: Slot, inventory order
