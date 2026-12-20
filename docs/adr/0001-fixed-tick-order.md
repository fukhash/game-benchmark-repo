# Fixed tick order inside `sim.step`

All state changes of a **run** happen in one fixed order per **tick**: advance time, move the player, spawn enemies, expire and apply status effects, fire weapons, let enemies act, resolve deaths and progression, then set the end state. Deterministic results and save/load equivalence need this order, and the order must not depend on table iteration order. Each weapon fires in acquisition order, and status effects process in a fixed order (poison, burn, slow, vulnerability).
