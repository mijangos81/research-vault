---
name: capture-knowledge
description: Capture one Learning, Problem solved, Idea, Tip or Decision into the current project's KNOWLEDGE.md and the matching hub file in the research-vault (Learnings.md, Problems solved.md, Ideas.md, Tips.md, Decisions.md). Use when the user says "capture this", "save this as a learning / idea / tip / decision", "note this fix", or answers a capture offer, and when the session rules say to offer a capture (after a non-trivial fix, an interpretable analysis result, a sent reply, a deliberate methodological choice, or the end of a session). Also use for the Spanish requests "captura esto", "guarda este aprendizaje / idea / consejo / decisión".
---

# capture-knowledge

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

Files one knowledge item twice: under its project (`<project root>/KNOWLEDGE.md`) and across all projects by type (a hub file at the vault root). The vault path is in the session context ("research-vault: vault at …"); if it is missing, run `rv-config get vault_path` from the plugin's `scripts/` folder (two folders above this skill's base directory). If no vault is configured, offer the setup-vault skill and stop.

## Five item types

| Type | Letter | Meaning | Hub file |
|---|---|---|---|
| Learning | `L` | A fact, behaviour or non-obvious mechanism you now know. | `Learnings.md` |
| Problem solved | `P` | A concrete bug or issue and how it was fixed. Link the commit or PR. | `Problems solved.md` |
| Idea | `I` | Something to try later. Stays a `- [ ]` checkbox until done. | `Ideas.md` |
| Tip | `T` | A reusable how-to or snippet. Actionable, not just a fact. | `Tips.md` |
| Decision | `D` | A deliberate choice and the reason for it. Optional `- alternatives:` sub-bullet. | `Decisions.md` |

## Steps

### 1. Offer in one line (when proactive)

> Capture? (L = learning / P = problem / I = idea / T = tip / D = decision / skip)

If the user says `skip` or ignores it, do nothing and do not ask again in the same turn.

### 2. Resolve the project

1. The current folder is inside a git repository → the repository root; the project name is its folder name.
2. Otherwise the current folder; the project name is its folder name.
3. The current folder is the home folder, the vault itself or `/` → ask: "Which project? (or 'misc')". `misc` items go to `<vault>/knowledge/misc.md` and use `[[misc]]` in the hub.

The project name must match the project's `## <name>` heading in `projects.md` when one exists, because the dashboard links hub entries to projects by that name.

### 3. Draft the entry

One sentence of substance, then tags. Date is today, `YYYY-MM-DD`.

### Hub entry format

```
- **2026-01-05** [[river-ne]]: LD-based Ne is biased downwards when sampled individuals include full siblings. #ne-estimation #relatedness
- **2026-01-05** [[river-ne]]: Filtering step dropped every locus on one plate; cause was a sample-sheet offset, fixed in commit a1b2c3d. #snp-filtering #qc
- [ ] **2026-01-05** [[river-ne]]: Compare the temporal Ne estimate with the LD estimate on the 2024 samples. #ne-estimation
- **2026-01-05** [[river-ne]]: Rarefy private allele counts to the smallest sample size before comparing populations. #popgen #rarefaction
- **2026-01-05** [[river-ne]]: Use call rate 0.95 rather than 0.99 because the stricter threshold removed most loci from the low-coverage plate. #snp-filtering
```

The per-project `KNOWLEDGE.md` entry carries the same text without the project link, and may add sub-bullets:

```
- **2026-01-05** — Filtering step dropped every locus on one plate; cause was a sample-sheet offset. #snp-filtering #qc
  - links: https://example.org/commit/a1b2c3d
- **2026-01-05** — Use call rate 0.95 rather than 0.99 for the low-coverage plate. #snp-filtering
  - alternatives: 0.99 (rejected: removed most loci from one plate)
```

### 4. Pick tags

Before writing, list the tags already in use and reuse them first:

```bash
grep -hoE '#[A-Za-z][A-Za-z0-9-]+' "<vault>"/*.md "<vault>"/knowledge/*.md 2>/dev/null | sort | uniq -c | sort -rn | head -40
```

Tag rules (they keep tags usable in grep and in Obsidian's graph):

1. Lowercase kebab-case: `#ne-estimation`, `#variant-calling`.
2. Software and package names keep their published case: `#Stacks`, `#ANGSD`.
3. No dots (Obsidian truncates a tag at `.`) and no underscores.
4. No status tags: Ideas use the `- [ ]` / `- [x]` checkbox.
5. Projects are wikilinks (`[[river-ne]]`), never tags.

### 5. Write to the project's `KNOWLEDGE.md`

If the file does not exist, create it:

```markdown
# Knowledge — <project name>

Captured items for this project. Five sections, append-only. See [[Learnings]], [[Problems solved]], [[Ideas]], [[Tips]], [[Decisions]] for the view across projects.

## Learnings

## Problems solved

## Ideas

## Tips

## Decisions
```

Append the entry at the end of its section. If the section heading is missing, add it at the end of the file first. Never reorder or reformat existing entries.

When the file is first created, link it into the vault so the vault (and Obsidian, if used) sees it:

```bash
mkdir -p "<vault>/knowledge"
ln -sfn "<project root>/KNOWLEDGE.md" "<vault>/knowledge/<project name>.md"
```

### 6. Mirror to the hub

Insert the hub line **at the top of the bullet list** in the matching hub file (newest first), in the format above:

- `[[project name]]` must match the file name of the link in `<vault>/knowledge/` exactly.
- Tags end the line, with `#` and no commas.
- Keep the line under about 150 characters; the full entry lives in `KNOWLEDGE.md`.
- If a hub file is missing, run setup-vault to restore it; never invent a different structure.

### 7. Confirm in one line

> Captured: [L] river-ne — LD-based Ne and full siblings (KNOWLEDGE.md + Learnings.md)

Nothing more.

## Editing existing entries

- **Idea done:** flip `- [ ]` to `- [x]` in both files. If it became a fix, also capture a `P` entry that refers to it.
- **Correction:** edit the line in place in both files.
- **Tag rename:** ask before renaming a tag across many entries.

## Patterns across projects

When asked what recurs across projects: pull every hub line (`grep -hE '^- ' "<vault>"/{Learnings,"Problems solved",Ideas,Tips,Decisions}.md`), group by tag and then by project, and report the tags that appear in two or more projects as a short list.

## What not to capture

- Routine refactors with no insight, or anything obvious from the diff.
- Information already in the project's `CLAUDE.md` or README.
- Ephemeral session state (which file is open, which terminal).
- Anything that fails the test: "if I read this in six months, will the reason still matter?"

## Anti-patterns

- Capturing while the user is mid-debug: wait for the resolution.
- Multi-paragraph entries: one sentence plus metadata, and a link for the rest.
- New sections: five only.
- Writing a project's `KNOWLEDGE.md` outside that project's root.
