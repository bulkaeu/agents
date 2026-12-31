# Project fit

Whether a change fits the project it lands in: it reuses what the project already has, follows the
patterns its neighbours follow, and leaves nothing dead behind. Code can be correct and still fail
this, and a diff read on its own does not show it, because the other half of the evidence is in files
the change never touched.

## When it applies

To changes to code, tests, queries, schemas or configuration. A change to prose only gets no
project-fit check, and the reply says so.

| Reader | Use |
| --- | --- |
| The implementer of a build step | Before writing new code: *Written rules first*, *Duplication* and *Patterns*, to find what to reuse and what to match |
| The reviewer of a build step or a whole run | Everything up to *Another service or repository*. That section's findings go in `Declined to judge` |
| The pull-request reviewer who checks project fit | The same sections. That section's findings go in `Reported only` |
| Whoever fixes a finding | *Fixing*, with *Do not flag* and *Another service or repository* for what stays unfixed |

## Written rules first

Read `AGENTS.md`, `CLAUDE.md` and any contributing guide in the checkout **and in each parent
directory up to the home directory**. A workspace's rules often sit above the repository, where a
search of the checkout never finds them.

## Duplication

1. **List what the change adds:** every new function, class, constant, type, query, pattern (such as a
   regular expression), test helper and repeated block.
2. **Search the repository for each one**, for code that does the same job. Search by what it does and
   not only by its name, because a copy usually has a different name:
   - its literals;
   - the calls it makes;
   - its error text;
   - the columns it reads.
3. **Compare the new code with itself, across files.** Two new copies in one change duplicate each
   other as surely as a new copy of old code. A condition written out in several places of the change
   is a repeated block too, above all when the project gives other such conditions a name.
4. **When the project's instructions name a shared library checkout, search that too**, read-only.
5. **When you were given a base branch, search it as well as the checkout**, before you call something a
   copy or say that nothing similar exists: `git grep <pattern> <base branch>`. The other copy may have
   just moved or gone there. Code the change itself moved or removed is not another copy. With no base
   branch given, skip this search.

Example: a change adds `formatAmount(cents)` to an invoice module. A search for `formatAmount` finds
nothing. A search for its `/ 100` and `toFixed(2)` finds `centsToText` in the receipts module, which
does the same job.

## Patterns

For each new or changed unit, open **the two nearest existing units of the same kind** — for a new
endpoint, two endpoints; for a new job, two jobs — and compare:

- where it lives, its name and its layer;
- how it reports errors and how it logs;
- how it gets settings, clients and dates;
- the shape of its data types;
- how its tests are laid out.

It is a finding **only when the neighbours agree with each other and the change departs from them with
no reason given**. Neighbours that disagree show there is no pattern to follow.

**Compare the bodies too, not only the shape.** The nearest existing unit is also the likeliest
original. A new unit that is its neighbour with a column, a key or a word changed is a *Duplication*
finding, and that one neighbour is enough to show it.

## Leftovers

- **Code the change makes unreachable**: a function whose last caller it removed, or a branch that can
  no longer be taken.
- **Edits that do not serve the change's purpose.**

## Evidence

For project-fit findings only, this replaces the usual demand for a concrete failure ("these inputs,
this wrong result"). A copy gives the right answer today; the harm comes when one side changes. Every
other kind of finding still needs its failure.

- **Write one finding per copied rule, and quote every copy in it**: the new `file:line` and each existing
  `file:line`. Name the search that shows there are no more, and **say what goes out of step** when one
  of them changes.
- **When the copies guard money, permissions or security**, name each place that would stay unguarded if
  only one were fixed.
- **A pattern finding quotes at least two neighbours.** One neighbour is an example, not a pattern.
- **A leftover finding has one place to quote, not two.** For dead code, quote its `file:line` and name
  the search that found no remaining caller, or the condition that can no longer be true. For an edit
  that does not serve the change's purpose, quote the edit and say why the change does not need it.
- **A claim that nothing similar exists names the searches that were run**, so a reader can judge
  whether they would have found it.

Example: "`invoice/format.ts:12` repeats the rounding in `receipts/text.ts:40`. When the rounding rule
changes in one, an invoice and its receipt show different totals."

## Severity

- **Medium** — any one of these:
  - the copies already behave differently;
  - the copied rule guards money, permissions or security;
  - a written project rule is broken.
- **Low** — any other copied logic, however short, any other pattern departure, or a leftover.
- **Very Low** — only when the fix cannot change behaviour: a repeated literal replaced by the constant
  that holds the same value, or a name.

## Do not flag

- **A mirror the project keeps on purpose.** A comment saying the copy is meant is enough. Without one,
  the two sides must be unable to share code, such as another service or package, and two or more
  mirrors of the same kind must already exist. Several modules of one service repeating a helper, a
  constant or a check is not a mirror, even when it is the project's habit. When the change adds such
  a copy, that is one finding for the whole group, with every copy quoted, graded by *Severity* as
  usual.
- **A helper every test module defines for itself.**
- **Formatting that the linter owns**, or that most of the repository does not follow.
- **A copy the plan ordered.**
- **Taste.**

## Another service or repository

When the two copies are in different services or packages, or the fix needs a second repository, the
finding is reported and not fixed. It goes in its own section of the reply:

- `Reported only` in a pull-request review;
- `Declined to judge` in a build's step review.

It has no severity and never enters the fix loop.

## Fixing

- **Reuse the existing code, or extract one helper inside the same service or package.** No helper that
  would have a single caller.
- **Existing callers keep their behaviour.** Where the two copies differ, a test covers the difference.
- **An existing file outside the change may be edited only when `git status --porcelain -- <file>`
  prints nothing.** Any output means someone's uncommitted work is in it, and a peer's work is never
  touched.
- **A Very Low fix changes no behaviour**, so it stays in the closing pass: the one round of nit fixes
  after the last review, which nobody reviews again.
- **In a build, a fix may need an existing file outside the step's Scope**, the list of files the step
  may change. When the finding is Low or above and that file is in the same service and clean by the
  check above, the controller adds it to the Scope by a logged ruling. The finding is not closed as a
  Low that departs from the step's wording.
