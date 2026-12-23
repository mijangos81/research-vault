#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
NP="$RV_ROOT/scripts/new-project.sh"
export GIT_AUTHOR_NAME="Test Author" GIT_AUTHOR_EMAIL="t@example.org" GIT_COMMITTER_NAME="Test Author" GIT_COMMITTER_EMAIL="t@example.org"

vault() { VAULT="$SANDBOX/vault"; "$RV_ROOT/scripts/setup-vault.sh" "$VAULT" >/dev/null; }
newdir() { mkdir -p "$SANDBOX/work/$1"; printf '%s' "$SANDBOX/work/$1"; }
titles() { node -e "const p=require('$RV_ROOT/templates/vault/parser.js');const t=require('fs').readFileSync(process.argv[1],'utf8');console.log(p.parseMarkdown(t).map(x=>x.title+':'+x.status).join(','))" "$1"; }
commits() { git -C "$1" rev-list --count HEAD 2>/dev/null; }

test_r_project() {
  vault; local d; d="$(newdir rproj)"
  (cd "$d" && "$NP" --lang r --objective "Test the R layout." >/dev/null)
  local f
  for f in rproj.Rproj README.md KNOWLEDGE.md info/TODO.md LICENSE .gitignore reports/findings.qmd reports/stepBystep.qmd reports/references.bib \
           articles data figures scripts input_files outputs info reports; do assert_file "$d/$f"; done
  assert_contains "$(cat "$d/reports/findings.qmd")" "engine: knitr" "R engine"
  assert_eq "rproj:Active" "$(titles "$VAULT/projects.md")" "tracker block"
  assert_file "$VAULT/knowledge/rproj.md" "knowledge link"
  assert_eq "$d/KNOWLEDGE.md" "$(readlink "$VAULT/knowledge/rproj.md")" "link target"
  assert_eq 1 "$(commits "$d")" "one initial commit"
  assert_contains "$(cat "$d/LICENSE")" "Test Author" "licence holder from git identity"
}

test_python_project() {
  vault; local d; d="$(newdir pyproj)"
  (cd "$d" && "$NP" --lang python --objective "Test the Python layout." >/dev/null)
  assert_no_file "$d/pyproj.Rproj" "no Rproj"
  assert_contains "$(cat "$d/reports/findings.qmd")" "jupyter: python3" "Python engine"
  assert_contains "$(cat "$d/.gitignore")" "__pycache__/" "python ignore"
  assert_contains "$(cat "$d/.gitignore")" ".venv/" "venv ignore"
}

test_tracker_fields_from_arguments() {
  vault; local d; d="$(newdir args)"
  (cd "$d" && "$NP" --lang r --objective "Obj." --priority P1 --tags "ne-estimation, popgen" --stakeholders "Ada <ada@example.org>" --link https://example.org/args >/dev/null)
  local block
  block="$(cat "$VAULT/projects.md")"
  assert_contains "$block" "- **Priority:** P1" "priority"
  assert_contains "$block" "- **Tags:** ne-estimation, popgen" "tags"
  assert_contains "$block" "- **Stakeholders:** Ada <ada@example.org>" "stakeholders"
  assert_contains "$block" "- **Links:** https://example.org/args" "link"
  assert_contains "$block" "- **Where I left off:** $(date +%Y-%m-%d): initialised project skeleton." "where I left off"
}

test_rerun_keeps_everything() {
  vault; local d out; d="$(newdir again)"
  (cd "$d" && "$NP" --lang r --objective "Once." >/dev/null)
  out="$(cd "$d" && "$NP" --lang r --objective "Twice.")"
  assert_not_contains "$out" "created " "nothing created on rerun"
  assert_contains "$out" "tracker kept" "tracker kept"
  assert_eq 1 "$(commits "$d")" "still one commit"
  assert_eq 1 "$(grep -c '^## again' "$VAULT/projects.md")" "one tracker block"
}

test_existing_repo_appends_gitignore_no_commit() {
  vault; local d out; d="$(newdir pkg)"
  git -C "$d" init -q -b main; printf 'foo\n' > "$d/.gitignore"; git -C "$d" add .gitignore; git -C "$d" commit -q -m base
  out="$(cd "$d" && "$NP" --lang r --objective "Inside a repo.")"
  assert_contains "$(cat "$d/.gitignore")" "foo" "existing rule kept"
  assert_contains "$(cat "$d/.gitignore")" "# === Added by start-project" "marker block"
  assert_contains "$(cat "$d/.gitignore")" "articles/" "created path ignored"
  assert_contains "$out" "appended .gitignore" "reported"
  assert_contains "$out" "git kept" "git kept"
  assert_eq 1 "$(commits "$d")" "no new commit"
  out="$(cd "$d" && "$NP" --lang r --objective "Again.")"
  assert_eq 1 "$(grep -c '^# === Added by start-project' "$d/.gitignore")" "marker block not duplicated"
}

test_unclosed_comment_tracker_not_created() {
  vault; local d out before; d="$(newdir broken)"
  printf '\n<!-- an unclosed note\n' >> "$VAULT/projects.md"
  before="$(cat "$VAULT/projects.md")"
  out="$(cd "$d" && "$NP" --lang r --objective "Broken tracker.")"
  assert_contains "$out" "tracker not-created unclosed-comment" "reported"
  assert_eq "$before" "$(cat "$VAULT/projects.md")" "projects.md untouched"
  assert_file "$d/KNOWLEDGE.md" "other steps still done"
}

test_inserts_after_last_project() {
  vault; local d; d="$(newdir second)"
  (cd "$SANDBOX/work" && mkdir -p first && cd first && "$NP" --lang r --objective "First." >/dev/null)
  (cd "$d" && "$NP" --lang python --objective "Second." >/dev/null)
  assert_eq "first:Active,second:Active" "$(titles "$VAULT/projects.md")" "order"
  assert_eq "-->" "$(grep -v '^[[:space:]]*$' "$VAULT/projects.md" | tail -n 1)" "field reference comment still last"
  assert_eq 0 "$(node -e "const p=require('$RV_ROOT/templates/vault/parser.js');console.log(p.parseQuickTasks(require('fs').readFileSync('$VAULT/projects.md','utf8')).length)")" "quick tasks untouched"
}

test_no_vault() {
  local d out; d="$(newdir solo)"
  out="$(cd "$d" && "$NP" --lang r --objective "No vault.")"
  assert_contains "$out" "tracker not-created no-vault" "reported"
  assert_file "$d/KNOWLEDGE.md" "project files created"
}

test_bad_lang_exit2() {
  local d; d="$(newdir badlang)"
  (cd "$d" && "$NP" --lang julia --objective "x" >/dev/null 2>&1)
  assert_eq 2 "$?" "unknown language refused"
}

test_refuses_home_exit2() {
  vault; printf 'secret\n' > "$HOME_FAKE/secret.txt"
  (cd "$HOME_FAKE" && HOME="$HOME_FAKE" "$NP" --lang r --objective "Home." >/dev/null 2>&1)
  assert_eq 2 "$?" "home refused"
  assert_no_file "$HOME_FAKE/.git" "no repo in home"
  assert_no_file "$HOME_FAKE/KNOWLEDGE.md" "nothing created in home"
}

test_refuses_vault_root_exit2() {
  vault
  (cd "$VAULT" && "$NP" --lang r --objective "Vault." >/dev/null 2>&1)
  assert_eq 2 "$?" "vault root refused"
  assert_no_file "$VAULT/.git" "no repo in vault"
}

test_refuses_folder_containing_vault_exit2() {
  vault
  (cd "$SANDBOX" && "$NP" --lang r --objective "Parent." >/dev/null 2>&1)
  assert_eq 2 "$?" "parent of vault refused"
  assert_no_file "$SANDBOX/.git" "no repo above vault"
}

test_commits_only_created_paths() {
  vault; local d; d="$(newdir withdata)"
  printf 'id,value\n' > "$d/raw.csv"
  (cd "$d" && "$NP" --lang r --objective "Existing data." >/dev/null)
  local files; files="$(git -C "$d" ls-files)"
  assert_not_contains "$files" "raw.csv" "pre-existing file not committed"
  assert_contains "$files" "README.md" "created file committed"
}

test_subfolder_of_repo_no_nested_git() {
  vault; local d out; d="$(newdir mono)"
  git -C "$d" init -q -b main; git -C "$d" commit -q --allow-empty -m base
  mkdir -p "$d/sub"
  out="$(cd "$d/sub" && "$NP" --lang r --objective "Sub." 2>&1)"
  assert_no_file "$d/sub/.git" "no nested repository"
  assert_contains "$out" "git kept" "existing repo detected"
  assert_eq 1 "$(commits "$d")" "no commit in the outer repo"
}

test_worktree_no_reinit() {
  vault; local d out; d="$(newdir base)"
  git -C "$d" init -q -b main; git -C "$d" commit -q --allow-empty -m base
  git -C "$d" worktree add -q "$SANDBOX/work/wt" -b wt
  printf 'x <- 1\n' > "$SANDBOX/work/wt/analysis.R"
  out="$(cd "$SANDBOX/work/wt" && "$NP" --lang r --objective "Worktree." 2>&1)"
  assert_contains "$out" "git kept" "worktree detected"
  assert_eq 1 "$(commits "$SANDBOX/work/wt")" "no commit made"
  [ -f "$SANDBOX/work/wt/.git" ]; assert_eq 0 "$?" ".git is still the worktree file"
}

test_same_name_conflict_exit3() {
  vault
  mkdir -p "$SANDBOX/labA/analysis" "$SANDBOX/labB/analysis"
  (cd "$SANDBOX/labA/analysis" && "$NP" --lang r --objective "A." >/dev/null)
  (cd "$SANDBOX/labB/analysis" && "$NP" --lang r --objective "B." >/dev/null 2>&1)
  assert_eq 3 "$?" "name clash refused"
  assert_eq "$SANDBOX/labA/analysis/KNOWLEDGE.md" "$(readlink "$VAULT/knowledge/analysis.md")" "link still points to A"
  assert_no_file "$SANDBOX/labB/analysis/KNOWLEDGE.md" "nothing created in B"
}

test_input_files_not_ignored() {
  vault; local d; d="$(newdir inputs)"
  (cd "$d" && "$NP" --lang r --objective "Inputs." >/dev/null)
  printf 'a,b\n' > "$d/input_files/derived.csv"
  git -C "$d" check-ignore -q input_files/derived.csv
  assert_eq 1 "$?" "input_files is not ignored"
  mkdir -p "$d/reports/findings_files"; printf 'x' > "$d/reports/findings_files/f.png"
  git -C "$d" check-ignore -q reports/findings_files/f.png
  assert_eq 0 "$?" "Quarto render folder is ignored"
}

test_spanish_project() {
  local v="$SANDBOX/vault" d="$SANDBOX/river-ne" out
  "$RV_ROOT/scripts/setup-vault.sh" "$v" --language es >/dev/null
  mkdir -p "$d"
  out="$(cd "$d" && "$RV_ROOT/scripts/new-project.sh" --lang python --objective "Estimar Ne.")"
  assert_contains "$out" "tracker created" "tracker entry"
  assert_contains "$(cat "$d/README.md")" "## Estructura" "Spanish README"
  assert_contains "$(cat "$d/KNOWLEDGE.md")" "## Problems solved" "canonical headings"
  assert_contains "$(cat "$d/info/TODO.md")" "## Pendientes" "Spanish to-do list"
  assert_contains "$(cat "$d/reports/findings.qmd")" "lang: es" "Quarto language"
  assert_contains "$(cat "$d/reports/stepBystep.qmd")" "# Métodos" "Spanish methods stub"
  assert_contains "$(cat "$v/projects.md")" "- **Next step:** Definir el primer objetivo de análisis." "Spanish tracker text, canonical field"
}

run_tests
