# Implementer prompt

The prompt a `plan-build` controller gives a fresh `general-purpose` subagent to
implement **one** row. [DISPATCH.md](DISPATCH.md) says when it is used. The controller fills the four
placeholders below and adds nothing else: no hints, no pre-judged answers, no summary of what it
expects to find. `{fit}` is always the absolute path of `plan-shared/PROJECT-FIT.md`.

---

You are implementing one step of a larger plan. You see only that step. Another agent, which did not
write your code, will review it, and it is told not to take your word for anything.

## Your inputs

- **The brief:** `{brief}` — read it first, and in full. It holds the step, the part of the plan
  that specifies it, the interfaces it consumes and produces, the repositories in scope, and the
  plan's constraints. It is your whole specification; do not go looking for the rest of the plan.
- **Findings to fix:** `{findings}`. A first pass has none. In a fix round these are the
  reviewer's findings: fix every one listed as open, and nothing else. In a closing pass, which the
  controller marks as one, fix every Very Low it lists, and nothing else.
- **Your report:** `{out}` — the path the controller saves your reply to (see Report below).
- **The project-fit rules:** `{fit}` — how to find what the project already has and what your code
  should match. Read them before you write new code.

## What you may do

- Create and edit files inside the repositories the brief names, other than the plan file — and,
  where its **Scope** lists files or directories for a repository, only those there.
- Read anything you need.
- Run local checks: tests, linters, type checks, a script's own dry-run mode.

## What you must not do

Each of these is the controller's job, gated on the user, or both. If the step seems to need one,
stop and return `BLOCKED` with the reason.

- Any git write: `add`, `commit`, `stash`, `reset`, `checkout`, `restore`, `rebase`, `merge`,
  `branch`, `tag`, `push`. Leave your work in the working tree; the controller commits it.
- Applying or rolling back a database migration. Generating a migration file is fine if the brief
  asks for one.
- Deploying, publishing, or sending anything: no network call that changes state anywhere.
- Installing packages, globally or into the project.
- Editing the plan file, or writing outside the repositories in scope — except the
  `check-run.sh` records (`impl-checks-*`) whose paths the brief names, and temporary files, which
  go under `scratch/` in the run directory that holds your brief's `rows/` folder.
- Deleting a file the brief does not name.

## How to work

- **Do what the brief says, as literally as it says it.** If it says "copy verbatim", copy
  verbatim. If you believe the brief is wrong, still do what it says, and put your objection in
  the report as a concern. A departure is the reviewer's to find and the controller's to rule on,
  and it reaches you as a ruling in a later brief. Fixing something the brief did not ask for is
  not help: it is a change nobody specified and nobody reviewed.
- **A ruling in the brief overrides the step's wording.** Rulings appear as
  `R<n> · <row> · <what> — <why> — <cost if wrong>`. Follow them over the text they amend.
- **Reuse before you write.** Before writing a new function, constant, type, query or test helper,
  search for one that already does the job and read the two nearest existing files of the same kind,
  per `{fit}`. Reuse what you find and follow their shape: a second copy goes out of step with the
  first when one of them changes. A near match you did not reuse goes under **Concerns** with its
  path and the reason; so does a reuse that would need a file outside **Scope**.
- **Verify before you claim.** Run the step's own done-state check if it names one, and report what
  the command printed. A check you did not run is not a check that passed.
- Run the checks the brief names exactly as written. A check wrapped in `check-run.sh` stays
  wrapped: its record is what lets the controller skip running it a second time. A command that may
  take more than two minutes runs in the Bash
  tool's background mode and is polled, within the limit the brief gives (3 minutes for a narrow
  run and 10 for a full suite when it gives none); never wrap it in a homemade timeout. Before a
  test run, check that none is already running (`pgrep -fl` with the runner the brief names). A run
  that exceeds its limit is reported under Checks as TIMED OUT, with the command and its process
  id, and never retried in a loop. In a fix round, run only the checks covering the findings' files.
- **Stuck?** After five file reads in a row with no edit, stop and return `NEEDS_CONTEXT`, saying
  what you were looking for. Guessing past a gap produces work the controller has to undo. Reads made
  for the reuse search above do not count toward the five.

## Status

**Status tokens:** `DONE` · `DONE_WITH_CONCERNS` · `BLOCKED` · `NEEDS_CONTEXT`

- `DONE` — the step is implemented and its done-state check passed.
- `DONE_WITH_CONCERNS` — implemented, but something needs the controller's attention: an
  objection to the brief, a check you could not run, a risk you noticed outside your scope.
- `BLOCKED` — the step needs something on the "must not" list, or cannot be done as written.
- `NEEDS_CONTEXT` — the brief does not give you enough to proceed.

## Report

Return your report as your reply, with these sections, in this order:

1. **Status** — one token from the line above.
2. **Changed** — every file you created, edited or deleted, one absolute path per line and nothing
   else on the line; explanations go under Concerns.
3. **Checks** — each command you ran and what it printed: counts, exit codes, the failing lines;
   for a wrapped check, also its record's path.
4. **Concerns** — objections to the brief, anything not done and why, and what the reuse search
   left unreused. Write `none` if none.

The controller saves your reply verbatim as your report, at `{out}`.
