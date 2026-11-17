# How to fill out `reports/stepBystep.qmd`

`stepBystep.qmd` is the project's **methods document**: a manuscript-grade account of *how the pipeline works and why it is built that way*. It complements `findings.qmd`, which records what the pipeline produced.

## The rule that defines it

**Method and rationale, not results.** Run-by-run numbers and the decision history belong in `findings.qmd`. A reader who wants "what did we find" goes there; a reader who wants "how do I reproduce this, and why this estimator" comes here. A short preliminary-results summary is fine; the detail lives in findings.

## Structure

It reads like a journal article's Methods, which makes it reproducible and forces each design choice to be defended:

1. **Lede** (one unnumbered paragraph): the problem, the approach and the pipeline's architecture.
2. **Background and design choices:** the constraints first, then the decisions that follow from them, each justified and cited. Include at least one **rejected alternative and why it was rejected**.
3. **Pipeline overview:** every script or step with a one-line role.
4. **Methods:** one numbered subsection per step, with the script in the heading: `## 2. SNP filtering (02_filter.R)`.
5. **Software and data availability:** tool versions, and why a version matters where it does.
6. **References:** full author-year list.

## Each method subsection gives

1. **What the step does**, in scientific prose ("Loci were retained if their call rate was at least 0.95").
2. **The formal definition**: the estimator or model as an equation where one exists.
3. **Parameters and defaults**, named exactly as in the code (`MIN_CALL_RATE = 0.95`), so the document doubles as a parameter reference.
4. **The justification, cited**: why this estimator, threshold or design.
5. **Reproducibility traps** that affect whether someone can re-run the step correctly, with the reason. For example: a sort that treated chromosome names as text put `chr10` before `chr2` and misplaced windows until the order was fixed.

## Tone

- Manuscript register: present tense for what the method does, past tense for what was run; mostly third person.
- Citations carry the design: a choice with neither a citation nor a stated reason reads as arbitrary.
- Display equations for defined estimators; inline maths for symbols.
- Name code precisely: scripts, parameters, output paths.
- Date method changes inline under their step, framed as a method change with its rationale.

## stepBystep vs findings

| | `stepBystep.qmd` | `findings.qmd` |
|---|---|---|
| Answers | How does it work, and why? | What did it produce, and what follows? |
| Register | Methods section: cited, mostly passive | Log: evidence-anchored, decision-oriented |
| Anchored to | Literature and the formal method | Scripts, files and runs |
| Structure | Stable sections | Append-only numbered sections, later ones dated |
| Changes | Slowly, as the method changes | Often, as results accrue |

## The header

The stub sets `bibliography: references.bib` (in `reports/`) so citations render, numbered sections and a table of contents. Keep all three.
