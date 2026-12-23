---
name: log-activity
description: Append one time-stamped line to today's activity log in the research-vault (activity/YYYY-MM-DD.md), grouped by project. Use when the user says "log this", "log what I did", "/log <text>", or answers a log offer, and when the session rules say to offer a log (after a visible milestone such as a merge, a sent report, a finished run or a meeting; after a long multi-step action; at the end of a session). Accepts work done in Claude Code and offline work (meetings, reading, fieldwork). Also use for the Spanish requests "registra esto", "anota lo que hice".
---

# log-activity

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

Records what was done, one line per meaningful unit of work, in one Markdown file per day. The vault path is in the session context ("research-vault: vault at …"); if it is missing, run `rv-config get vault_path` from the plugin's `scripts/` folder (two folders above this skill's base directory). If no vault is configured, offer the setup-vault skill and stop.

Activity is what you did; knowledge is what you learned. When both apply, log the activity here and capture the insight with capture-knowledge.

## Steps

### 1. Offer in one line (when proactive)

> Log activity? (y / type a description / skip)

On `y`, draft a one-sentence entry from the conversation, show it, and write it. On `skip` or no answer, do nothing and do not ask again in the same turn. Skip entries that duplicate one already in today's file.

### 2. Date and time

Local date `date +%Y-%m-%d` and time `date +%H:%M` (24-hour).

### 3. Project

In this order:

1. The user names the project as the first word of the entry.
2. The current folder is inside a git repository → the repository's folder name.
3. Otherwise the current folder's name, unless it is the home folder, the vault or `/`.
4. Offline wording (meeting, call, read, reading, seminar, fieldwork, talked to) → `offline`.
5. Otherwise ask: "Which project? (or 'offline')".

The name must match the project's `## <name>` heading in `projects.md` when one exists, because the dashboard links activity to projects by that name.

### 4. Compose the line

One sentence, past tense, at most about 120 characters, with a result where there is one. No `#tags` in activity lines: activity links to projects through the section heading only. A literal hash in code goes in backticks (`` `#SBATCH` ``).

### Daily file format

```
# 2026-01-05

## [[river-ne]]
- 09:30 — Filtered SNPs at call rate 0.95; 8,412 loci left.
- 14:10 — LD-based Ne finished for both populations; results in outputs/ne/.

## [[frog-chytrid-survey]]
- 11:00 — Re-ran qPCR plate 2 with fresh standards; controls passed.

## offline
- 16:00 — Lab meeting on the sampling plan for next season.
```

The separator between time and text is an em dash (`—`) with a space on each side; the dashboard ignores lines with a hyphen instead.

### 5. Write

- If `<vault>/activity/YYYY-MM-DD.md` does not exist, create it with `# YYYY-MM-DD` and a blank line, then register it in `<vault>/activity/activity-log.md`: add `- [[YYYY-MM-DD]]` as the first bullet under the `## YYYY-MM` heading for that month, creating the month heading (newest month first, directly below the intro) if needed.
- If the project's `## [[project]]` section exists, append the line at the end of that section. Otherwise add the section at the end of the file (keep `## offline` sections as they are) and put the line under it.
- To backfill another day, write to that day's file explicitly; never mix days in one file.

### 6. Confirm in one line

> Logged 09:30 [river-ne]: filtered SNPs at call rate 0.95.

Nothing more.

## What not to log

- Per-command noise: one entry per meaningful unit of work.
- Plans and to-dos: those belong in `projects.md` (Next step) or as Ideas.
- Sensitive content: passwords, keys, unpublished personal details about other people.

## Relationship to the tracker

A project's "Where I left off" in `projects.md` is the latest activity for that project, rewritten as state. After logging a milestone, the session rules offer to update it through projects-tracker, so catch-up reads current state.
