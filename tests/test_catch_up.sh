#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
CU="$RV_ROOT/scripts/catch-up.sh"
WIDE="--days 100000"

section() { # print one section's body from catch-up output
  printf '%s\n' "$1" | awk -v h="## $2" '$0==h{on=1;next} /^## (project|tracker|activity|knowledge|git|flags)$/{on=0} on'
}

build_fixture() {
  VAULT="$SANDBOX/vault"
  "$RV_ROOT/scripts/setup-vault.sh" "$VAULT" >/dev/null
  cat > "$VAULT/projects.md" <<'MD'
# Quick tasks

# Projects

<!--
## ghost

- **Status:** Active
-->

---

## demo-project

- **Objective:** Estimate Ne.
- **Status:** Active
- **Where I left off:** 2026-01-04: filtered SNPs.
- **Next step:** Run LD-based Ne.

---

## paused-project

- **Status:** Paused

---
MD
  printf '# 2026-01-03\n\n## [[demo-project]]\n- 10:00 — Read the raw data.\n' > "$VAULT/activity/2026-01-03.md"
  printf '# 2026-01-04\n\n## offline\n- 09:00 — Seminar.\n' > "$VAULT/activity/2026-01-04.md"
  printf '# 2026-01-05\n\n## [[demo-project]]\n- 09:30 — Filtered again.\n- 14:10 — Ne finished.\n\n## [[other-project]]\n- 11:00 — Other work.\n' > "$VAULT/activity/2026-01-05.md"
  PROJ="$SANDBOX/work/demo-project"
  mkdir -p "$PROJ"
  cat > "$PROJ/KNOWLEDGE.md" <<'MD'
# Knowledge — demo-project

## Learnings
- **2026-01-01** — First. #a
- **2026-01-06** — Sixth. #a

## Problems solved
- **2026-01-02** — Second. #b

## Ideas
- [ ] **2026-01-05** — Fifth. #c

## Tips
- **2026-01-03** — Third. #d

## Decisions
- **2026-01-04** — Fourth. #e
MD
  git -C "$PROJ" init -q -b main
  git -C "$PROJ" -c user.name=t -c user.email=t@example.org commit -q --allow-empty -m init
}

test_full_report() {
  build_fixture
  local out
  out="$(cd "$PROJ" && "$CU" $WIDE)"
  assert_eq "## project ## tracker ## activity ## knowledge ## git ## flags" \
    "$(printf '%s\n' "$out" | grep -E '^## (project|tracker|activity|knowledge|git|flags)$' | tr '\n' ' ' | sed 's/ $//')" "section order"
  assert_eq "demo-project" "$(section "$out" project)" "project name"
  assert_contains "$(section "$out" tracker)" "**Where I left off:** 2026-01-04: filtered SNPs." "tracker block"
  assert_not_contains "$(section "$out" tracker)" "paused-project" "tracker stops at block end"
  assert_eq "2026-01-05 14:10 — Ne finished." "$(section "$out" activity | head -n 1)" "newest activity first"
  assert_eq 3 "$(section "$out" activity | grep -c .)" "only this project's activity"
  assert_eq 5 "$(section "$out" knowledge | grep -c .)" "five knowledge entries"
  assert_contains "$(section "$out" knowledge | head -n 1)" "Sixth." "newest knowledge first"
  assert_contains "$(section "$out" git)" "unpushed: no-upstream" "unpushed line"
}

test_stale_flag() {
  build_fixture
  assert_contains "$(section "$(cd "$PROJ" && "$CU" $WIDE)" flags)" "tracker-may-be-stale" "stale flag"
}

test_not_stale_when_tracker_newer() {
  build_fixture
  sed -i.bak 's/2026-01-04: filtered/2026-01-06: filtered/' "$VAULT/projects.md"
  assert_not_contains "$(section "$(cd "$PROJ" && "$CU" $WIDE)" flags)" "tracker-may-be-stale" "no stale flag"
}

test_no_tracker_block() {
  build_fixture
  local out
  out="$(cd "$PROJ" && "$CU" --project other-project $WIDE)"
  assert_contains "$(section "$out" flags)" "no-tracker-block" "flag"
  assert_contains "$(section "$out" activity)" "Other work." "activity for named project"
}

test_block_inside_comment_ignored() {
  build_fixture
  assert_contains "$(section "$(cd "$PROJ" && "$CU" --project ghost $WIDE)" flags)" "no-tracker-block" "commented block ignored"
}

test_in_home_no_project_exit0() {
  build_fixture
  local out rc
  out="$(cd "$HOME_FAKE" && HOME="$HOME_FAKE" "$CU" $WIDE)"; rc=$?
  assert_eq 0 "$rc" "exit code"
  assert_contains "$(section "$out" flags)" "no-project" "no-project flag"
  assert_contains "$(section "$out" tracker)" "active projects: demo-project" "lists active projects"
}

test_in_vault_root_no_project() {
  build_fixture
  git -C "$VAULT" init -q -b main
  assert_contains "$(section "$(cd "$VAULT" && "$CU" $WIDE)" flags)" "no-project" "vault root is not a project"
}

test_non_git_dir_flag() {
  build_fixture
  mkdir -p "$SANDBOX/work/plain"
  local out
  out="$(cd "$SANDBOX/work/plain" && "$CU" $WIDE)"
  assert_eq "plain" "$(section "$out" project)" "project from folder name"
  assert_contains "$(section "$out" flags)" "not-a-git-repo" "flag"
  assert_contains "$(section "$out" flags)" "no-knowledge-file" "flag"
}

test_no_vault_flag() {
  mkdir -p "$SANDBOX/work/x"
  local out rc
  out="$(cd "$SANDBOX/work/x" && "$CU")"; rc=$?
  assert_eq 0 "$rc" "exit code"
  assert_contains "$(section "$out" flags)" "no-vault" "flag"
}

test_default_window_excludes_old() {
  build_fixture
  local today
  today="$(date +%Y-%m-%d)"
  printf '# %s\n\n## [[demo-project]]\n- 08:00 — Today'"'"'s work.\n' "$today" > "$VAULT/activity/$today.md"
  local act
  act="$(section "$(cd "$PROJ" && "$CU")" activity)"
  assert_contains "$act" "Today's work." "recent file included"
  assert_not_contains "$act" "Ne finished." "old file excluded by default window"
}

test_future_deadline_does_not_hide_staleness() {
  build_fixture
  sed -i.bak 's/^- \*\*Status:\*\* Active$/- **Status:** Active\
- **Deadline:** 2027-06-30/' "$VAULT/projects.md"
  grep -q '2027-06-30' "$VAULT/projects.md" || fail "fixture: deadline not inserted"
  assert_contains "$(section "$(cd "$PROJ" && "$CU" $WIDE)" flags)" "tracker-may-be-stale" "stale despite a future deadline"
}

test_project_flag_uses_linked_folder() {
  build_fixture
  ln -s "$PROJ/KNOWLEDGE.md" "$VAULT/knowledge/demo-project.md"
  local out
  out="$(cd "$HOME_FAKE" && HOME="$HOME_FAKE" "$CU" --project demo-project $WIDE)"
  assert_eq 5 "$(section "$out" knowledge | grep -c .)" "knowledge from the linked folder"
  assert_contains "$(section "$out" git)" "unpushed: no-upstream" "git from the linked folder"
  assert_not_contains "$(section "$out" flags)" "not-a-git-repo" "no git flag"
  assert_not_contains "$(section "$out" flags)" "no-knowledge-file" "no knowledge flag"
}

test_project_flag_without_link() {
  build_fixture
  printf 'x\n' > "$PROJ/dirty.txt"
  local out
  out="$(cd "$PROJ" && "$CU" --project other-project $WIDE)"
  assert_contains "$(section "$out" flags)" "no-project-folder" "flag"
  assert_eq "(none)" "$(section "$out" git)" "no git state from the current folder"
  assert_eq "(none)" "$(section "$out" knowledge)" "no knowledge from the current folder"
}

run_tests
