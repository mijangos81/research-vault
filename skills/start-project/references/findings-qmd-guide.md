# How to fill out `reports/findings.qmd`

`findings.qmd` is the project's **findings log**: an append-only record of *what the analysis produced and what to take from it*. A collaborator, or you in six months, should be able to read it and understand the results without re-running anything.

## The rule that defines it

**Findings, not methods.** How the pipeline works goes in `stepBystep.qmd`. When you catch yourself explaining how to run something, move it there; here, state what it produced and what it means. Open with a short lede that says so:

> This document records the findings produced while estimating effective population size for the river populations. Methods are described in `stepBystep.qmd`; this document records what the analysis produced and what to take from it.

## Structure

A findings log grows over the life of a project, so it is a sequence of self-contained numbered sections rather than a one-off Results/Discussion. Early sections follow the pipeline in order (samples → filtering → estimation → evaluation). Later sections are **dated entries** as new analyses, fixes and decisions land: `# 9. Re-estimating Ne without first-degree relatives (2026-03-02)`. Use `##` subsections for detail.

## What each finding contains, in this order

1. **What was produced:** the number, table or output, with its source. Name the script and lines, the output file, the parameter value. A reader must be able to find where every number came from.
2. **What it means:** the substantive interpretation (biological, statistical, operational). A bare number is not a finding.
3. **The consequence:** a decision, a recommendation, a follow-up, or "validated / pending".

## Section types worth reusing

- **Pipeline-stage funnel:** input → output counts with retention percentages, in a fixed-width block, then the interpretation.
- **Estimate table:** one row per group, each interpreted; edge cases (capped, NA) flagged with what they mean downstream.
- **Decision record:** what was decided, the evidence and the reason. Record rejected approaches too: experiment, outcome, decision, lesson.
- **Evaluation:** metrics across conditions with the deciding cell in **bold**, then a ranked recommendation and its trade-offs.
- **Bug or audit entry (dated):** root cause, fix, and how to recognise the trap next time.
- **Status:** an explicit "validated / pending" list so readers know how mature each result is.

## Tone

- Quantify rather than qualify: "retention rose to 34 %", not "improved substantially". Give the n and the threshold.
- Anchor every claim to a script, file or parameter.
- Say which run a number comes from (pilot or full; in-sample or held-out) when it matters.
- State limitations inline, with their size.
- Tables for comparisons; fixed-width blocks for funnels and quantiles.

## Conventions for a long-running log

- **Offload detail to companion files** (a parameter sweep, a debugging log) and cite their paths; the log keeps the result and the so-what.
- **Cross-reference by section number.** When a later section tests an earlier prediction, say so ("lower, as predicted in §7").
- **Keep wrong predictions visible.** Record the contradiction and why the earlier reasoning misled; do not delete it.
- **Keep one quotable claim sentence** for the headline result and narrow it in place as evidence accrues.
- **List locked decisions** (thresholds, naming, recoding) so later sections do not silently reopen them.
- **Triage surprising results as numbered hypotheses** (H1, H2, …), each marked rejected, decisive test or pending, with its evidence.

## The header

The stub renders to self-contained HTML with numbered sections and a table of contents; a commented `pdf:` block is ready for PDF output. Keep `number-sections: true`, because section numbers are how the log is cross-referenced.
