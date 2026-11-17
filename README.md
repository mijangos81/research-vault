# research-vault

A Claude Code plugin that keeps your research projects' state in plain Markdown, so every new session can pick up where the last one stopped.

By Luis Mijangos

## Why

Claude Code starts every session knowing nothing about your projects. Each time you return to an analysis you explain again which filters you settled on, which run failed and why, and what you meant to do next. Across a dozen projects, that re-explaining becomes a real share of the working day, and the details that matter most (the threshold you rejected, the bug that cost an afternoon) are the ones most likely to be lost.

research-vault keeps that state on disk, in one folder of Markdown files that you and Claude both read:

- **`projects.md`**, a tracker with one block per project: objective, status, priority, deadline, **Where I left off** and **Next step**.
- **`activity/`**, one file per day, a time-stamped line for each meaningful piece of work, grouped by project.
- **Five knowledge hubs** (`Learnings`, `Problems solved`, `Ideas`, `Tips`, `Decisions`), with every item also filed in the project's own `KNOWLEDGE.md`.
- **A dashboard** that renders all of it in a browser.

When you ask a new session to "get up to date", the catch-up skill reads the project's tracker block, its recent activity, its newest knowledge entries and its git state, and reports the current position in a few lines. At milestones and at the end of a session, Claude offers to log what was done, capture what was learnt and update the tracker, so the next catch-up reads current state rather than last month's.

Three rules shape the design:

1. **Raw is not curated.** Claude sees everything in a session; almost none of it is worth keeping. The hubs hold only what you chose to promote, one sentence per item. If every observation went in, the curated layer would become a log nobody reads.
2. **Strict formats are load-bearing.** The dashboard parses the files with regular expressions and silently skips a line it cannot read: `- Status: Active` (missing the bold markers) vanishes without an error. The skills write the exact formats, and the test suite runs each skill's examples through the dashboard's own parser.
3. **Clean before you ingest.** References are verified before they reach your library: zotero-import requires CrossRef and OpenAlex to agree on a DOI and doi.org to resolve it, and writes nothing when in doubt.

Everything is a plain text file in a folder you choose. Obsidian is optional: open the vault in it and the wikilinks and tags become a graph.

## Install

In Claude Code:

```
/plugin marketplace add mijangos81/research-vault
/plugin install research-vault@research-vault
```

Then start a new session and say "set up research-vault". The setup-vault skill asks where the vault should live (default `~/research-vault`) and creates it. Nothing in your existing Claude Code configuration is edited: the plugin's session hook tells Claude where the vault is and when to offer a log or a capture.

## A day with it

1. Open Claude Code in a project folder and say **"get up to date"**. You get the state, the next step, anything done since the tracker was last updated, and uncommitted or unpushed work.
2. Work as usual. After a result worth keeping, Claude offers one line: `Log + capture + update tracker? (l / c / t / all / skip)`.
3. Open the dashboard with `~/research-vault/start-dashboard.sh` to see every project, its next step and its recent activity.

## Skills

| Skill | What it does |
|---|---|
| `setup-vault` | Creates or refreshes the vault; never overwrites your files. |
| `catch-up` | One-step resume for the current project from tracker, activity, knowledge and git. |
| `capture-knowledge` | Files one Learning, Problem solved, Idea, Tip or Decision in the project and in its hub. |
| `log-activity` | Adds a time-stamped line to today's activity file. |
| `projects-tracker` | Edits `projects.md` in the strict format the dashboard reads, including session updates. |
| `start-project` | Sets up an R or Python research project: folders, Quarto report stubs, tracker entry, first commit, optional private GitHub repository. |
| `zotero-import` | Verifies pasted citations or DOIs and imports them into Zotero. |

## Requirements

- macOS or Linux, with bash and git.
- Python 3 for the dashboard and for zotero-import.
- For zotero-import: Zotero desktop with the Better BibTeX plugin, and Zotero's local API enabled (Settings → Advanced → "Allow other applications on this computer to communicate with Zotero").
- Optional: the GitHub CLI (`gh`) if you want start-project to create repositories.

## What leaves your machine

- **zotero-import** sends the citation text or DOI to CrossRef, OpenAlex and doi.org. If you set a contact email, it goes in the User-Agent of every one of those requests, so CrossRef, OpenAlex and doi.org all receive it (CrossRef and OpenAlex ask API clients to identify themselves).
- **start-project** contacts GitHub only if you ask it to create a repository.
- Nothing else makes a network call. Your vault, config (`~/.config/research-vault/config.json`) and hook state (`~/.local/state/research-vault/`) stay local.

## Optional companions

- **[Obsidian](https://obsidian.md)**: open the vault folder as an Obsidian vault for the graph view across projects, tags and days.
- **[claude-mem](https://github.com/thedotmack/claude-mem)**: automatic memory of every session, a raw layer underneath the curated one this plugin keeps.

## Development

```
bash tests/run.sh               # bash, Python and Node suites
claude plugin validate .
```

## Licence

MIT. See `LICENSE`.
