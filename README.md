# maki-checkpoint

A handoff checkpoint compaction policy for [maki](https://github.com/tontinton/maki). Each compaction writes a checkpoint the next model resumes from, and a later compaction updates the previous checkpoint instead of summarizing it again.

Requires maki 0.8.0 or newer.

## Install

Add to `~/.config/maki/init.lua`:

```lua
maki.pack.add({ "https://github.com/fff7d1bc/maki-checkpoint" })
```

The first load asks to approve the package and its permissions: `agent`, `session_read`, `session_write`.

## What it does

- The first compaction writes a handoff checkpoint: goal, current task and mode, instructions and constraints, decisions and rejected alternatives, discoveries, progress, one next action, open questions and artifacts.
- The rebuilt transcript starts with a checkpoint header instead of "What did we do so far?".
- A later compaction anchors the previous checkpoint, drops it from the input, and asks the summarizer to update it.
- The anchor is dropped when `req:estimate` says the prompt plus the reserve does not fit, so an oversized checkpoint cannot fail every overflow retry.
- The resume message tells the model to read the Next action, re-check what it is about to change, and not redo completed work.
- `/compact` and configured instructions are appended last by maki.

The layer sits above the built-in compaction plugin and replaces its prompts, rebuilt messages and resume text. Remove the package to return to maki's default compaction.
