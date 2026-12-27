---
name: strategic-compact
description: Context compaction strategy guide. Defines what to preserve during compaction and when to suggest it, preventing information loss.
origin: ECC-iOS
---

# Strategic Compact

Guide for managing context window compaction without losing critical information.

## When to Activate

- When edit count reaches threshold (tracked by suggest-compact.js hook)
- Before manual `/compact` invocation
- When PreCompact hook fires

## Preservation Checklist

Before any compaction, ensure these are preserved (written to session state or mentioned in compact summary):

1. **Current tasks** — what is being worked on right now, including task IDs
2. **Changed files** — list of files modified in this session and why
3. **Unresolved issues** — blockers, open questions, pending decisions
4. **Architecture decisions** — choices made during this session with rationale
5. **User feedback** — corrections, preferences, or approach changes the user requested

## Compaction Timing

The `suggest-compact.js` hook tracks edit count via a temp file:

- **15 edits**: first suggestion ("Consider compacting to preserve context")
- **30 edits**: stronger suggestion
- **Every 15 edits thereafter**: repeated suggestion

## PreCompact Behavior

When PreCompact fires, the hook should:

1. Read current session state from `~/.claude/sessions/`
2. Output preservation checklist items to stderr as reminders
3. Save a snapshot to the session file before compaction proceeds
