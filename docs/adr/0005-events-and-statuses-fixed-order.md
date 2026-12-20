# Fixed processing order for status effects and weapons

Status effects on an enemy always process in the order Poison, Burn, Slow, Vulnerability. Owners of weapons always process in **acquisition order**. Enemies always process in array order. No simulation loop uses `pairs()`, because Lua does not fix the order of `pairs()`. This is what makes two **runs** with the same **seed** identical across Lua 5.1, 5.4 and 5.5.
