# Save files use strict JSON with a version number

A **save file** is strict JSON text written and read by a small pure-Lua codec. It stores a format version and the full state of a **run** at a **tick** boundary, including the random generator state. Loading never runs Lua code. The loader rejects unknown keys, wrong types, wrong versions, non-finite numbers and bad enum values, and returns an error instead of a partial state. The upgrade chooser is a function, so it is not stored; `load` takes it as an argument like `new`.
