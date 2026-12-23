# research-vault

English | [Español](README.es.md)

A Claude Code plugin that records your research progress, decisions and next steps in plain Markdown, ready for the next session.

By Luis Mijangos

## Why

When you return to an analysis, you need more than the code: which filters you chose, why a run failed and what you planned to try next. Reconstructing those details takes time, especially when you're moving between projects.

research-vault keeps those notes in a folder you and Claude can read:

- `projects.md`: a tracker with each project's objective, status, priority, deadline, "Where I left off" and "Next step".
- `activity/`: a daily log with time-stamped entries grouped by project.
- Five shared files (`Learnings`, `Problems solved`, `Ideas`, `Tips`, `Decisions`), with each item also saved in the project's own `KNOWLEDGE.md`.
- A browser dashboard showing your projects, activity and saved knowledge.

When you ask a new session to "get up to date", the catch-up skill reads these notes alongside the project's Git state and gives you a short update. At milestones and session end, Claude offers to log activity, capture what you learnt and update the tracker.

The plugin follows three rules:

1. The five shared files, called knowledge hubs, contain only items you choose to save, one sentence per item. Keeping these separate from the activity log makes lessons and decisions easier to find.
2. The dashboard expects specific Markdown formatting. For example, it silently skips `- Status: Active` because the field name is missing its bold markers. The skills write the required format, and the tests check their examples against the dashboard's parser.
3. Before importing a reference into Zotero, zotero-import checks that CrossRef and OpenAlex agree on its digital object identifier (DOI) and that doi.org resolves it. If verification fails, it imports nothing.

You choose where the vault lives and can read or edit its notes in any text editor. Obsidian is optional if you want to explore the links and tags as a graph.

The plugin works in English and Spanish. You choose the language when you set up the vault, and you can change it later. File and field names are the same in both.

## Install

In Claude Code:

```
/plugin marketplace add mijangos81/research-vault
/plugin install research-vault@research-vault
```

Then start a new session and say "set up research-vault". The setup-vault skill asks for the language and where to create the vault (default `~/research-vault`). A hook runs when a session starts to tell Claude where the vault is and when to offer to save notes. Another hook lets Claude read the plugin's own skill files without asking you each time; it approves nothing else. Setup leaves your existing Claude Code configuration unchanged.

## A day with it

1. Open Claude Code in a project folder and say "get up to date". Claude summarises where you left off, what to do next and any work since the last tracker update, including uncommitted or unpushed changes.
2. Work as usual. After a result worth keeping, Claude offers one line: `Log + capture + update tracker? (l / c / t / all / skip)`.
3. Run `~/research-vault/start-dashboard.sh` to see your projects and recent activity in the dashboard. If you chose a different vault folder, run the script from there.

## Skills

| Skill | What it does |
|---|---|
| `setup-vault` | Creates or refreshes the vault; never overwrites your files. |
| `catch-up` | One-step resume for the current project from tracker, activity, knowledge and Git. |
| `capture-knowledge` | Files one Learning, Problem solved, Idea, Tip or Decision in the project and in its hub. |
| `log-activity` | Adds a time-stamped line to today's activity file. |
| `projects-tracker` | Edits `projects.md` in the strict format the dashboard reads, including session updates. |
| `start-project` | Sets up an R or Python research project: folders, Quarto report stubs, tracker entry, first commit, optional private GitHub repository. |
| `zotero-import` | Verifies pasted citations or DOIs and imports them into Zotero. |

## Requirements

- macOS (Linux untested), with bash and Git.
- Python 3 for the dashboard and for zotero-import.
- For zotero-import: Zotero desktop with the Better BibTeX plugin, and Zotero's local API enabled (Settings → Advanced → "Allow other applications on this computer to communicate with Zotero").
- Optional: the GitHub CLI (`gh`) if you want start-project to create repositories.

## What leaves your machine

- zotero-import sends citation details or DOIs to CrossRef, OpenAlex and doi.org for verification. If you set a contact email, all three services receive it in the request's User-Agent header (CrossRef and OpenAlex ask API clients to identify themselves).
- start-project contacts GitHub only if you ask it to create a repository.
- Your vault, config (`~/.config/research-vault/config.json`) and hook state (`~/.local/state/research-vault/`) are stored locally. Nothing else makes a network call.
- Vault content that Claude reads is sent to the model with the rest of the conversation, like any file Claude Code reads.

## Optional companions

- [Obsidian](https://obsidian.md): open the vault folder to browse connections between projects, tags and days.
- [claude-mem](https://github.com/thedotmack/claude-mem): keeps session history automatically; research-vault keeps the notes you choose to save.

## Development

```
bash tests/run.sh               # bash, Python and Node suites
claude plugin validate .
```

## Licence

MIT. See `LICENSE`.
