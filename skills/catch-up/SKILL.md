---
name: catch-up
description: Bring a new session up to date on the current project in one step, from the research-vault tracker (Where I left off, Next step), the project's recent activity log lines, its newest KNOWLEDGE.md entries and its git state. Use when the user says "get up to date", "catch up", "where was I", "where did I leave off", "what's the state of this project", or runs /catch-up. Read-only. Also use for the Spanish requests "ponte al día", "¿dónde me quedé?", "¿en qué estado está este proyecto?".
---

# catch-up

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

Gives the user the current state of a project without them re-explaining it. All facts come from files on disk; never fill gaps from memory or guesswork.

## Steps

1. **Gather.** Run the script from the current folder. The plugin root is two folders above this skill's base directory (the "Base directory for this skill" line shown when the skill loads):

   ```bash
   "<plugin root>/scripts/catch-up.sh"            # current project
   "<plugin root>/scripts/catch-up.sh" --project <name>  # git and knowledge come from the folder linked in the vault
   "<plugin root>/scripts/catch-up.sh" --days 90  # widen the activity window (default 30 days)
   ```

   It prints six sections: `## project`, `## tracker`, `## activity`, `## knowledge`, `## git`, `## flags`.

2. **Handle the flags first:**
   - `no-vault`: say no vault is configured and offer the setup-vault skill. Stop.
   - `no-project`: the session is in the home folder, the vault or `/`. The tracker section lists the Active projects; ask which one, then rerun with `--project`.
   - `no-tracker-block`: the project has no entry in `projects.md`. Report what the activity and git sections show, then offer to add a tracker entry (projects-tracker skill).
   - `tracker-may-be-stale`: activity is newer than the tracker's latest date. Report it and offer to update Where I left off and Next step.
   - `no-project-folder`: with `--project`, the vault has no link to that project's folder (`<vault>/knowledge/<name>.md`), so git state and knowledge entries are unknown. Report the tracker and activity only, and say the folder is not linked.
   - `not-a-git-repo`, `no-knowledge-file`: mention only if relevant.

3. **Report** in this shape, under about 150 words, plain language, no preamble:

   - **State:** the tracker's Where I left off.
   - **Next step:** the tracker's Next step.
   - **Since then:** activity lines dated after the tracker's date, newest first (omit if none).
   - **Uncommitted / unpushed:** from the git section: modified or untracked files, unpushed commit count (omit if clean).
   - **Recent knowledge:** one or two entries, only if they bear on the next step.

   End with one line offering to start on the next step, or to update the tracker if it was flagged stale.

## Rules

- Read-only: this skill never edits a file. Updates go through projects-tracker, capture-knowledge or log-activity.
- If two sources disagree (for example the tracker says a branch was merged but git shows it unmerged), report both and say which is newer.
- Do not paste the raw sections back to the user.
