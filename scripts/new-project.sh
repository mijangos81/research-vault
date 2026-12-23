#!/usr/bin/env bash
# new-project.sh --lang r|python --objective TEXT [--priority P1|P2|P3]
#                [--tags TEXT] [--stakeholders TEXT] [--link URL]
#
# Bootstrap a research project in the current folder: folder layout, README,
# KNOWLEDGE.md, info/TODO.md, LICENSE, .gitignore, Quarto report stubs,
# a tracker block in the vault's projects.md, a link to KNOWLEDGE.md in the
# vault, and a first git commit when the folder is not already a repository.
# The text of the created files follows the language in the config (en or es);
# file names, KNOWLEDGE.md headings and tracker fields are the same in both.
# Never overwrites. Prints one status line per item:
#   created|kept <path>, appended .gitignore,
#   tracker created|kept|not-created <reason>, git initialised|kept|<problem>
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RVC="$ROOT/scripts/rv-config"

usage() { echo "usage: new-project.sh --lang r|python --objective TEXT [--priority P1|P2|P3] [--tags TEXT] [--stakeholders TEXT] [--link URL]" >&2; exit 2; }

lang="" objective="" priority="P2" tags="—" stakeholders="—" link="—"
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage
  case "$1" in
    --lang) lang=$2 ;;
    --objective) objective=$2 ;;
    --priority) priority=$2 ;;
    --tags) tags=$2 ;;
    --stakeholders) stakeholders=$2 ;;
    --link) link=$2 ;;
    *) usage ;;
  esac
  shift 2
done
case "$lang" in r | python) ;; *) usage ;; esac
case "$priority" in P1 | P2 | P3) ;; *) usage ;; esac
[ -n "$objective" ] || usage
[ -n "$tags" ] || tags="—"
[ -n "$stakeholders" ] || stakeholders="—"
[ -n "$link" ] || link="—"

name="$(basename "$PWD")"
doc_lang="$("$RVC" get language 2>/dev/null)" || doc_lang=en
today="$(date +%Y-%m-%d)"
year="$(date +%Y)"
here="$(pwd -P)"

# Refuse folders where a project would sweep up unrelated files, and names
# that another project folder already uses (tracker, activity and knowledge
# entries are keyed by folder name).
vault="$("$RVC" get vault_path 2>/dev/null)" || vault=""
[ -n "$vault" ] && [ -d "$vault" ] || vault=""
home_p="$(cd "$HOME" 2>/dev/null && pwd -P)"
if [ "$here" = "/" ] || [ "$here" = "$home_p" ]; then
  echo "new-project: refusing to set up a project in $here (the home folder or /); create a project folder and run it there" >&2
  exit 2
fi
if [ -n "$vault" ]; then
  vault_p="$(cd "$vault" && pwd -P)"
  case "$vault_p/" in
    "$here/"*) echo "new-project: $here is the vault or contains it; choose a project folder outside the vault" >&2; exit 2 ;;
  esac
  link_path="$vault/knowledge/$name.md"
  if [ -L "$link_path" ]; then
    linked="$(dirname "$(readlink "$link_path")")"
    if [ "$(cd "$linked" 2>/dev/null && pwd -P)" != "$here" ]; then
      echo "new-project: a project named '$name' is already linked to $linked; rename this folder, or remove $link_path if that project has moved" >&2
      exit 3
    fi
  fi
fi

# Any existing repository counts, including worktrees and submodules (where
# .git is a file) and subfolders of a repository.
pre_git=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && pre_git=1
holder="$(git var GIT_AUTHOR_IDENT 2>/dev/null | sed 's/ <.*//')"
[ -n "$holder" ] || holder="the project authors"

created_paths=()
write_new() { # write_new PATH < content
  if [ -e "$1" ]; then
    cat > /dev/null
    echo "kept $1"
  else
    mkdir -p "$(dirname "$1")"
    cat > "$1"
    echo "created $1"
    created_paths+=("$1")
  fi
}

for d in articles data figures scripts input_files outputs info reports; do
  if [ -d "$d" ]; then echo "kept $d/"; else mkdir -p "$d"; echo "created $d/"; created_paths+=("$d/"); fi
done

if [ "$doc_lang" = es ]; then

if [ "$lang" = r ]; then scripts_note="Scripts de R y código auxiliar."; else scripts_note="Scripts de Python y código auxiliar."; fi
write_new README.md <<EOF
# $name

$objective

## Estructura

| Carpeta | Contenido |
|---|---|
| \`articles/\` | Artículos de referencia y PDF. |
| \`data/\` | Datos originales (solo lectura, nunca se editan). |
| \`figures/\` | Figuras y gráficos generados. |
| \`scripts/\` | $scripts_note |
| \`input_files/\` | Archivos intermedios derivados de \`data/\`. |
| \`outputs/\` | Resultados de los análisis (tablas, resúmenes). |
| \`info/\` | Notas del proyecto, metadatos y lista de tareas. |
| \`reports/\` | Informes de Quarto: \`findings.qmd\` (resultados) y \`stepBystep.qmd\` (métodos). |

## Conocimiento

En \`KNOWLEDGE.md\` están los aprendizajes, problemas resueltos, ideas, consejos y decisiones de este proyecto.
EOF

write_new KNOWLEDGE.md <<EOF
# Knowledge — $name

Conocimiento guardado de este proyecto. Hay cinco secciones y solo se agregan entradas. Para ver el conjunto de los proyectos, consulta [[Learnings]], [[Problems solved]], [[Ideas]], [[Tips]] y [[Decisions]].

## Learnings

## Problems solved

## Ideas

## Tips

## Decisions
EOF

write_new info/TODO.md <<EOF
# Lista de tareas — $name

Tareas más pequeñas que el **Next step** de \`projects.md\` y que no son ideas guardadas en \`KNOWLEDGE.md\`. Una tarea por viñeta, con la fecha en que se agregó; al terminarla, pásala a «Hechas» con la fecha de cierre y el commit que la cerró.

## Pendientes

## Hechas
EOF

else

if [ "$lang" = r ]; then scripts_note="R scripts and helper code."; else scripts_note="Python scripts and helper code."; fi
write_new README.md <<EOF
# $name

$objective

## Layout

| Folder | Purpose |
|---|---|
| \`articles/\` | Reference papers and PDFs. |
| \`data/\` | Raw data (read-only, never edit). |
| \`figures/\` | Generated figures and plots. |
| \`scripts/\` | $scripts_note |
| \`input_files/\` | Intermediate inputs derived from \`data/\`. |
| \`outputs/\` | Analysis outputs (tables, summaries). |
| \`info/\` | Project notes, metadata and the to-do list. |
| \`reports/\` | Quarto reports: \`findings.qmd\` (results) and \`stepBystep.qmd\` (methods). |

## Knowledge

See \`KNOWLEDGE.md\` for learnings, problems solved, ideas, tips and decisions captured during this project.
EOF

write_new KNOWLEDGE.md <<EOF
# Knowledge — $name

Captured items for this project. Five sections, append-only. See [[Learnings]], [[Problems solved]], [[Ideas]], [[Tips]], [[Decisions]] for the view across projects.

## Learnings

## Problems solved

## Ideas

## Tips

## Decisions
EOF

write_new info/TODO.md <<EOF
# To-do list — $name

Tasks smaller than the tracker's **Next step** in \`projects.md\` that are not captured Ideas in \`KNOWLEDGE.md\`. One item per bullet, dated when added; move to "Done" with the closing date and the commit that closed it.

## Open

## Done
EOF

fi

write_new LICENSE <<EOF
MIT License

Copyright (c) $year $holder

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

if [ "$lang" = r ]; then
  write_new "$name.Rproj" <<'EOF'
Version: 1.0

RestoreWorkspace: Default
SaveWorkspace: Default
AlwaysSaveHistory: Default

EnableCodeIndexing: Yes
UseSpacesForTab: Yes
NumSpacesForTab: 2
Encoding: UTF-8

RnwWeave: Sweave
LaTeX: XeLaTeX
EOF
  engine="engine: knitr"
else
  engine="jupyter: python3"
fi
if [ "$doc_lang" = es ]; then
  engine="lang: es"$'\n'"$engine"
  pdf_note="Para generar PDF (requiere una instalación de TeX; xelatex maneja Unicode):"
else
  pdf_note="For PDF output (needs a TeX install; xelatex handles Unicode):"
fi

qmd_header() { # qmd_header TITLE
  cat <<EOF
---
title: "$1 — $name"
author: "$holder"
date: "$year"
$engine
bibliography: references.bib
format:
  html:
    toc: true
    number-sections: true
    embed-resources: true
  # $pdf_note
  # pdf:
  #   pdf-engine: xelatex
  #   number-sections: true
---
EOF
}

if [ "$doc_lang" = es ]; then

write_new reports/findings.qmd < <(qmd_header Resultados; cat <<EOF

<!--
findings.qmd es el REGISTRO de resultados del proyecto: qué produjo el análisis
y qué se concluye de ello (los métodos van en stepBystep.qmd). Crece por
secciones numeradas; las posteriores llevan fecha. Para saber cómo llenarlo,
consulta references/findings-qmd-guide.es.md en la skill start-project.
-->

Este documento registra los resultados de $name. Los métodos se describen en \`stepBystep.qmd\`; aquí se registra qué produjo el análisis y qué se concluye de ello.

# 1. <Primer resultado>
EOF
)

write_new reports/stepBystep.qmd < <(qmd_header "Paso a paso"; cat <<'EOF'

<!--
stepBystep.qmd es el documento de MÉTODOS del proyecto: cómo funciona el flujo
de análisis y por qué se diseñó así, con el registro de un manuscrito y con
citas que respaldan las decisiones (los resultados van en findings.qmd). Para
saber cómo llenarlo, consulta references/stepbystep-qmd-guide.es.md en la
skill start-project.
-->

# Antecedentes y decisiones de diseño

# Descripción general del flujo de análisis

# Métodos

# Disponibilidad de software y datos

# Referencias
EOF
)

else

write_new reports/findings.qmd < <(qmd_header Findings; cat <<EOF

<!--
findings.qmd is the project's findings LOG: what the analysis produced and what
to take from it (methods live in stepBystep.qmd). It grows as numbered
sections, later ones dated. See the start-project skill's
references/findings-qmd-guide.md for how to fill it.
-->

This document records the findings produced in $name. Methods are described in \`stepBystep.qmd\`; this document records what the analysis produced and what to take from it.

# 1. <First finding>
EOF
)

write_new reports/stepBystep.qmd < <(qmd_header "Step by step"; cat <<'EOF'

<!--
stepBystep.qmd is the project's METHODS document: how the pipeline works and
why it is built that way, in manuscript register with cited design choices
(results live in findings.qmd). See the start-project skill's
references/stepbystep-qmd-guide.md for how to fill it.
-->

# Background and design choices

# Pipeline overview

# Methods

# Software and data availability

# References
EOF
)

fi

bib_note="BibTeX entries cited in this project's reports."
if [ "$doc_lang" = es ]; then bib_note="Entradas de BibTeX citadas en los informes de este proyecto."; fi
write_new reports/references.bib < <(printf '%% %s\n' "$bib_note")

# .gitignore: fresh file for a new repository; a marked, append-only block
# listing only what this run created when the folder was already a repository.
if [ "$pre_git" -eq 0 ]; then
  {
    printf '%s\n' "# macOS" ".DS_Store" "" "# Quarto render artefacts (anchored to reports/: a bare *_files/ would also hide input_files/)" "reports/*_files/" "reports/*_cache/" ".quarto/" "" "# Obsidian" ".obsidian/" ""
    if [ "$lang" = r ]; then
      printf '%s\n' "# R" ".Rproj.user/" ".Rhistory" ".RData" ".Ruserdata" ""
    else
      printf '%s\n' "# Python" "__pycache__/" "*.pyc" ".venv/" "venv/" ".ipynb_checkpoints/" ".pytest_cache/" ""
    fi
    printf '%s\n' "# Data (uncomment if data should never be committed)" "# data/" "# outputs/" "# input_files/"
  } > "${TMPDIR:-/tmp}/rv-gitignore.$$"
  write_new .gitignore < "${TMPDIR:-/tmp}/rv-gitignore.$$"
  rm -f "${TMPDIR:-/tmp}/rv-gitignore.$$"
else
  marker="# === Added by start-project (not part of this repo's history) ==="
  touch .gitignore
  added=0
  for p in "${created_paths[@]+"${created_paths[@]}"}"; do
    grep -qxF -- "$p" .gitignore && continue
    if ! grep -qxF -- "$marker" .gitignore; then printf '\n%s\n' "$marker" >> .gitignore; fi
    printf '%s\n' "$p" >> .gitignore
    added=1
  done
  if [ "$added" -eq 1 ]; then echo "appended .gitignore"; else echo "kept .gitignore"; fi
fi

# ---- Tracker block ---------------------------------------------------------

tracker_insert() {
  local f="$vault/projects.md" at tmp
  [ -f "$f" ] || { echo "tracker not-created no-projects-md"; return; }
  # One pass over the file, tracking HTML comments, to find (a) an unclosed
  # comment, (b) an existing live heading for this project, (c) where to insert:
  # after the last live project's '---', else after the first live '---' under
  # '# Projects', else after the comment that follows '# Projects'.
  at="$(awk -v h="## $name" '
    { line=$0; live=1
      if (inc) { live=0; if (index(line, "-->")) inc=0 }
      else if (index(line, "<!--")) { live=0; if (!index(line, "-->")) inc=1 }
      t=line; sub(/[[:space:]]+$/, "", t)
      if (live && t == h) found=1
      if (live && t ~ /^# Projects$/) { inp=1; after=NR; next }
      if (live && inp && t ~ /^# /) inp=0
      if (!inp) next
      if (!live) { if (!head && !first) after=NR; next }
      if (t ~ /^## /) { head=NR; sep=0; lastlive=NR; next }
      if (t ~ /^---$/) { if (head) { if (!sep) sep=NR } else if (!first) first=NR; next }
      if (head && !sep && t != "") lastlive=NR
    }
    END {
      if (inc) { print "unclosed-comment"; exit }
      if (found) { print "exists"; exit }
      if (!after) { print "no-projects-heading"; exit }
      if (head) print (sep ? sep : lastlive "+sep")
      else print (first ? first : after)
    }' "$f")"
  case "$at" in
    exists) echo "tracker kept"; return ;;
    unclosed-comment | no-projects-heading) echo "tracker not-created $at"; return ;;
  esac
  local lead=""
  case "$at" in *+sep) at="${at%+sep}"; lead=$'\n---\n' ;; esac
  local left="initialised project skeleton." next="Define the first analysis goal."
  if [ "$doc_lang" = es ]; then
    left="estructura inicial del proyecto creada."
    next="Definir el primer objetivo de análisis."
  fi
  tmp="$(mktemp "$vault/.projects.XXXXXX")" || { echo "tracker not-created write-failed"; return; }
  {
    head -n "$at" "$f"
    printf '%s\n## %s\n\n' "$lead" "$name"
    printf -- '- **Objective:** %s\n' "$objective"
    printf -- '- **Status:** Active\n'
    printf -- '- **Priority:** %s\n' "$priority"
    printf -- '- **Progress:** 0%%\n'
    printf -- '- **Deadline:** —\n'
    printf -- '- **Stakeholders:** %s\n' "$stakeholders"
    printf -- '- **Tags:** %s\n' "$tags"
    printf -- '- **Where I left off:** %s: %s\n' "$today" "$left"
    printf -- '- **Next step:** %s\n' "$next"
    printf -- '- **Links:** %s\n' "$link"
    printf -- '- **Notes:** —\n\n---\n'
    tail -n +"$((at + 1))" "$f"
  } > "$tmp"
  mv "$tmp" "$f"
  echo "tracker created"
}
if [ -z "$vault" ]; then
  echo "tracker not-created no-vault"
else
  tracker_insert
  mkdir -p "$vault/knowledge"
  link_path="$vault/knowledge/$name.md"
  if [ -L "$link_path" ] && [ "$(readlink "$link_path")" = "$PWD/KNOWLEDGE.md" ]; then
    echo "kept knowledge link"
  else
    ln -sfn "$PWD/KNOWLEDGE.md" "$link_path" && echo "created knowledge link"
  fi
fi

# ---- Git -------------------------------------------------------------------

if [ "$pre_git" -eq 1 ]; then
  echo "git kept"
else
  # Stage only what this run created: files already in the folder (raw data,
  # notes, credentials) are never committed on the user's behalf.
  if ! git init -q -b main 2>/dev/null; then
    echo "git not-initialised (git init failed)"
  elif ! git add -- "${created_paths[@]+"${created_paths[@]}"}" 2>/dev/null; then
    echo "git initialised (no commit: staging the created files failed)"
  elif git commit -q -m "Initial project skeleton" 2>/dev/null; then
    echo "git initialised"
  else
    echo "git initialised (no commit: set git user.name and user.email, then commit)"
  fi
fi
exit 0
