---
name: start-project
description: Bootstrap a research project in the current folder for R or Python, with standard folders, README, KNOWLEDGE.md, info/TODO.md, MIT LICENSE, .gitignore, Quarto report stubs (findings.qmd for results, stepBystep.qmd for methods), an entry in the research-vault tracker, a link in the vault, a first git commit, and optionally a private GitHub repository. Idempotent; never overwrites. Use when the user says "start a new project", "set up this folder as a project", "bootstrap a project" or runs /start-project. Also use when the user asks for help filling findings.qmd or stepBystep.qmd, to load the matching guide. Also use for the Spanish requests "inicia un proyecto", "crea un proyecto en esta carpeta".
---

# start-project

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

Sets up the current folder as a research project that the other research-vault skills understand. The project name is the folder name, and it becomes the project's tracker heading, the name in activity logs and hub entries, and the name catch-up looks up.

## Preconditions

Check first and stop with a one-line explanation if either fails:

- `git config user.name` and `git config user.email` are set (the first commit and the LICENSE use them).
- The current folder is a project folder: not the home folder, not `/`, not the vault and not a folder that contains the vault. The script refuses those (exit 2) because it would sweep unrelated files into the project; ask the user to create or `cd` into a project folder first.
- A vault is configured: the session context says "research-vault: vault at …". If not, offer the setup-vault skill. (The script still creates the project files without a vault, but the tracker entry and the vault link are skipped.)

## Steps

1. **Ask once, in one message:**
   1. Objective: one sentence, why the project exists. Required.
   2. Language: **R** or **Python**. Required.
   3. Priority: P1 / P2 / P3. Default P2.
   4. Tags: comma-separated, lowercase, hyphenated. Default none.
   5. Stakeholders: `Name <email>`, comma-separated. Default none.
   6. Create a private GitHub repository and push? Default **no**.

2. **Run the script** from the project folder. The plugin root is two folders above this skill's base directory:

   ```bash
   "<plugin root>/scripts/new-project.sh" --lang r|python --objective "<objective>" \
     [--priority P2] [--tags "<tags>"] [--stakeholders "<stakeholders>"]
   ```

   It prints one status line per item, and never commits files that were already in the folder: only what it created.
   - Exit code 2: a bad argument, or an unsuitable folder (home, `/`, the vault); the message says which.
   - Exit code 3: another folder with the same name is already a project (entries are keyed by folder name). Nothing was created. Ask the user to rename this folder, or to remove the old link named in the message if that project has moved.

3. **Handle the tracker line:**
   - `tracker not-created unclosed-comment`: `projects.md` has an HTML comment (`<!--`) that is never closed, so a new entry would be hidden from the dashboard. Tell the user where the unclosed comment is and ask them to fix it; then rerun (the rerun keeps everything else).
   - `tracker not-created no-vault`: offer setup-vault, then rerun.

4. **GitHub (only if the user said yes):** if `gh auth status` succeeds, run `gh repo create "<name>" --private --source=. --remote=origin --push`, then set the tracker's `Links` field to the repository URL through projects-tracker. If the folder was already inside a repository (`git kept`: a clone, a worktree, a submodule or a subfolder of a repository), do not create a GitHub repository: it would shadow the existing remote. If `gh` is missing or not logged in, say so and skip.

5. **Log it** with log-activity: "Bootstrapped project skeleton (<language>)."

6. **CLAUDE.md:** if the folder has none, run the built-in `/init` to write one from the new layout.

7. **Reply** with a compact summary: folder, language, what was created and what was kept, tracker entry, GitHub repository (created / skipped).

## Folder that is already a repository

The script never runs `git init` or commits inside an existing repository, including worktrees, submodules and subfolders of a repository. It appends the paths it created to `.gitignore` under a marked block, so the research scaffolding stays out of that repository's history.

## Filling the reports later

The two reports are complements: `findings.qmd` records what the analysis produced and what to take from it; `stepBystep.qmd` records how the pipeline works and why. When the user asks for help writing either, read the matching guide first:

- `references/findings-qmd-guide.md`
- `references/stepbystep-qmd-guide.md`

## Anti-patterns

- Overwriting any existing file: the script keeps whatever is there.
- Choosing a project name other than the folder name.
- Creating a public repository.
