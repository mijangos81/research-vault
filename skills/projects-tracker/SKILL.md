---
name: projects-tracker
description: Strict formatting rules for editing the research-vault project tracker (projects.md at the vault root), which both people and the HTML dashboard read. Use whenever adding, updating, pausing, completing or deleting a project or quick task, when a field (Status, Progress, Deadline, Stakeholders, Tags, Where I left off, Next step) changes, and when the session rules say to offer a tracker update at a milestone or at the end of a session. Also use for the Spanish requests "actualiza el proyecto", "actualiza dónde me quedé".
---

# projects-tracker

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

`projects.md` lives at the vault root. The vault path is in the session context ("research-vault: vault at …"); if it is missing, run `rv-config get vault_path` from the plugin's `scripts/` folder (two folders above this skill's base directory).

Two readers use the file: a person in an editor, and `projects-dashboard.html`, which parses it with regular expressions. **A field line that does not match the syntax below is silently dropped by the dashboard**, so the format is strict. The catch-up skill also reads "Where I left off" and "Next step", so keeping those two fields current is what lets a new session resume a project.

## File structure

```
# Quick tasks
- [ ] one-line items

# Projects
## project-name
- **Field:** value
```

Exactly two top headings, `# Quick tasks` and `# Projects`; never rename them. Each project is one `##` block under `# Projects`. HTML comments (`<!-- … -->`) hold the template notes and the field reference; never put a project inside one.

## Quick tasks

One task per line: `- [ ] text` pending, `- [x] text` done.

| Action | How |
|---|---|
| Mark done / undone | Swap `[ ]` and `[x]` on that line. |
| Add | New `- [ ]` line, above the done items where possible. |
| Delete | Remove the line. |
| Promote to project | Delete the line, add a project block. |

No nesting, no multi-line tasks, no fields on tasks.

## Projects

### Project template

```markdown
## <project-name>

- **Objective:** <one sentence: why this project exists>
- **Status:** <Active>
- **Priority:** <P2>
- **Progress:** <0%>
- **Deadline:** <YYYY-MM-DD or —>
- **Stakeholders:** <Name> <email@example.org>, <Name>
- **Tags:** <tag-one, tag-two>
- **Where I left off:** <YYYY-MM-DD: last concrete state>
- **Next step:** <one concrete action>
- **Links:** <https://example.org>
- **Notes:** <free text or —>

---
```

The `## <project-name>` heading should be the project's folder name, because capture-knowledge, log-activity and catch-up link entries to projects by that name.

### Field specifications

| Field | Format | Notes |
|---|---|---|
| `Objective` | One sentence | The reason the project exists. |
| `Status` | `Active` / `Paused` / `Blocked` / `Done` | Case-sensitive; drives dashboard counts. |
| `Priority` | `P1` / `P2` / `P3` | P1 urgent and important; P2 important; P3 someday. |
| `Progress` | `N%`, N from 0 to 100 | Drives the progress bar. |
| `Deadline` | `YYYY-MM-DD` or `—` | Never blank, never `N/A`. |
| `Stakeholders` | `Name <email>`, comma-separated | Email optional; `—` for none. |
| `Tags` | Comma-separated, lowercase, hyphenated | No `#` prefix here. |
| `Where I left off` | One or two sentences, dated | State, not narrative: what is true now. |
| `Next step` | One concrete action | "Run batch 2" beats "continue work". |
| `Links` | URLs, comma- or space-separated | Must start with `http://` or `https://`. |
| `Notes` | Free text | Catch-all; `—` for none. |

### Field syntax

Every field line must be exactly `- **Field name:** value`: hyphen, space, two asterisks, the field name, a colon, two asterisks, a space, the value.

- Correct: `- **Status:** Active`
- Dropped: `- Status: Active` (no asterisks)
- Dropped: `- **Status**: Active` (colon outside the asterisks)
- Dropped: `* **Status:** Active` (asterisk bullet)
- Dropped: `  - **Status:** Active` (indented)

Keep the canonical field order shown in the template; people scan it in that order.

### Common edits

| Request | Action |
|---|---|
| Update progress | Replace the whole `- **Progress:** …` line. |
| Mark done | `Status` → `Done`; suggest `Progress` → `100%`. |
| Update next step | Replace the whole `- **Next step:** …` line. |
| Add a stakeholder, tag or link | Append `, value` to the list, or replace `—`. |
| Add a project | Insert a template block after the last project's `---`, outside any comment. For a new project folder, prefer the start-project skill. |
| Delete a project | Remove from `## name` through its trailing `---`. |
| Pause or block | Set `Status`; put the reason in `Where I left off` or `Notes`. |

### Session updates

When the user accepts a tracker-update offer, or asks to "update where I left off":

1. Find the current project's block (project name as in capture-knowledge: the git repository's folder name, else the current folder's name).
2. Rewrite `Where I left off` as current state, starting with today's date: `2026-01-05: LD-based Ne finished for both populations; estimates in outputs/ne/summary.csv.`
3. Rewrite `Next step` as the single next action.
4. Leave every other field alone unless the user asks.
5. Confirm in one line: `Tracker updated: river-ne (Where I left off, Next step).`

If the project has no block, ask whether to add one; never create it silently.

## Anti-patterns

- New field names (`Owner`, `Team`): the dashboard drops them. Use `Notes` or ask.
- Renamed fields (`Last action` instead of `Where I left off`).
- Multi-sentence `Next step`.
- `N/A`, `none` or blank instead of `—`.
- Moving content between fields without asking.
- Editing the two top headings.

## After editing

Reload the dashboard page (served by `<vault>/start-dashboard.sh`) to see the change.
