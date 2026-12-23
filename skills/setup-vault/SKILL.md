---
name: setup-vault
description: Create or refresh the research-vault, the folder of plain Markdown files (project tracker, activity log, knowledge hubs, dashboard) that the other research-vault skills read and write. Use when the user says "set up research-vault", "create my vault", "move my vault", or when the session context says no vault is configured and the user asks to capture, log, track a project or catch up. Also use after a plugin update to refresh the dashboard files. Also use for the Spanish requests "configura research-vault", "crea mi vault".
---

# setup-vault

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

Creates the vault folder, copies the templates into it without overwriting anything the user has written, and records its location in the research-vault config file.

## Steps

1. **Ask once, in one message:**
   - Where should the vault live? Default `~/research-vault`. Any folder works, including one synced by a cloud drive.
   - Language: English (`en`) or Spanish (`es`). Default: the language the user writes in. It sets the text of new files, the dashboard and the session offers.
   - Optional: a contact email for reference lookups. zotero-import sends it with every lookup to CrossRef, OpenAlex and doi.org, which CrossRef and OpenAlex ask of API clients. Default: none.
   - Optional: the path of a `.bib` file that zotero-import should treat as the library export. Default: none.

   If the session context already names a vault and the user only wants a refresh, skip the questions and reuse that path.

2. **Run the setup script.** The plugin root is two folders above this skill's base directory (the "Base directory for this skill" line shown when the skill loads):

   ```bash
   "<plugin root>/scripts/setup-vault.sh" "<vault path>" --language en|es [--crossref-email "<email>"] [--bib "<path>"]
   ```

   Quote every path. Exit code 2 means the path is a file or lies inside the plugin folder: tell the user and ask for another path.

3. **Report in a few lines:** the vault path, how many files were created, kept and updated, and the config file path (the script's last line).

4. **Tell the user how to use it:**
   - Open the dashboard with `"<vault>/start-dashboard.sh"` (needs Python 3; stop it with Ctrl-C).
   - Optional: open the vault folder in Obsidian to get the graph view. Nothing requires Obsidian; every file is plain Markdown.
   - New sessions pick up the vault automatically. Start a project with the start-project skill, or add an existing one through projects-tracker.

## Rules

- Never delete or overwrite the user's hub files, `projects.md` or activity logs. The script only refreshes `projects-dashboard.html`, `parser.js` and `start-dashboard.sh`.
- Changing language: run the script with the same path and another `--language`. The dashboard, the offers and new files change; text already written is not translated.
- Moving a vault: run the script with the new path, then tell the user to move their existing files across by hand. Do not move them yourself.
