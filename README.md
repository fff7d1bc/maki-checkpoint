# maki-checkpoint

A handoff checkpoint compaction policy for [maki](https://github.com/tontinton/maki). Each compaction writes a checkpoint the next model resumes from, and a later compaction updates the previous checkpoint instead of summarizing it again.

Requires maki 0.8.0 or newer.

## Install

Add to `~/.config/maki/init.lua`:

```lua
maki.pack.add({ "https://github.com/fff7d1bc/maki-checkpoint" })
```

To pin this release:

```lua
maki.pack.add({ { src = "https://github.com/fff7d1bc/maki-checkpoint", version = "v0.1.0" } })
```

The first load asks to approve the package and its permissions: `agent`, `session_read`, `session_write`. After that the commit is recorded in `pack-lock.json` and loaded from disk without fetching; updates only happen with `/packupdate`.

## Uninstall

Remove the `maki.pack.add` entry from `~/.config/maki/init.lua`. That stops the package from loading and maki returns to its built-in compaction. `/packdel maki-checkpoint` removes the checkout as well.

## What it does

- The first compaction writes a handoff checkpoint: goal, current task and mode, instructions and constraints, decisions and rejected alternatives, discoveries, progress, one next action, open questions and artifacts.
- The rebuilt transcript starts with a checkpoint header instead of "What did we do so far?".
- A later compaction anchors the previous checkpoint, drops it from the input, and asks the summarizer to update it.
- The anchor is dropped when `req:estimate` says the prompt plus the reserve does not fit, so an oversized checkpoint cannot fail every overflow retry.
- The resume message tells the model to read the Next action, re-check what it is about to change, and not redo completed work.
- `/compact` and configured instructions are appended last by maki.

The layer sits above the built-in compaction plugin and replaces its prompts, rebuilt messages and resume text. Remove the package to return to maki's default compaction.
