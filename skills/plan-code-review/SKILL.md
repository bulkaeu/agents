---
name: plan-code-review
description: >-
  Reviews the code this session wrote, always, and the open pull requests it opened or
  pushed to; arguments only choose which PRs. One loop per checkout: a first look by
  /code-review feeds a round of independent reviewers: error handling, tests, general,
  comments, types, project fit and security. The session confirms each finding against
  the code, fixes the real ones at Low or above on its own paths, runs the repository's
  own checks and reviews again, three rounds at most, then fixes the Very Lows once. On
  a reviewed PR's branch it commits the work and the fixes under the project's commit
  rules and pushes once, at the end, only when the checks pass. It skips a PR unchanged since a
  clean review unless told "again", and never merges, force-pushes or comments. Use when
  the user invokes /plan-code-review, or asks to review and fix the session's code and
  its open pull requests before handing them over.
disable-model-invocation: true
argument-hint: "[again] [optional PR numbers or URLs]"
---

# Plan code review — the session's code and its open PRs, in one loop

Each checkout holding the session's work or one of its open pull requests is reviewed as a whole, fixed by
the session, checked, and reviewed again only where fixes were made. **This skill resolves no plan**: its
scope is the session's own work, never a plan's rows, so the plan ladder in
[CONVENTIONS.md](../plan-shared/CONVENTIONS.md) does not apply; its severity scale and model tiers do. Our
reviewers' prompt is [reviewer-prompt.md](reviewer-prompt.md); committing and pushing is in
[COMMIT-AND-PUSH.md](COMMIT-AND-PUSH.md), read once, at step 7.

## Hard rules

- **Own paths only.** The session edits, stages and commits only paths in its own scope (step 1; for a
  PR named by argument, step 2). A finding in a peer's path is reported, never fixed
  (`shared-state-between-agents.md`). One exception, in [PROJECT-FIT.md](../plan-shared/PROJECT-FIT.md),
  *Fixing*: a project-fit fix may edit a clean existing file in the same service or package. That file
  then counts as an own path, for the commit too.
- **Review, never let a reviewer write.** `/code-review` runs without `--fix` and without `--comment`,
  and `code-simplifier`, of the `pr-review-toolkit` plugin (*the toolkit*), is never dispatched: it edits.
- **Invoking this skill is the user's ask to push the session's commits on each reviewed PR's branch, once, at
  the end** — sha-pinned, to that PR's own head branch, only as `COMMIT-AND-PUSH.md` allows. It is never
  an ask to merge, force-push, comment on a PR, or reply to a review. That push replaces the `@{u}` push
  procedure and the no-upstream row of [STOPS.md](../plan-shared/STOPS.md) for this push only; STOPS.md
  governs every other gated action, unchanged, and `third-party-skills.md` the plugin.
- **Never switch a shared checkout's branch.** Review a PR where its branch lives, or in a new worktree.
- **Commit by explicit path**: `git add -- <paths>`, then `git commit --only -- <paths>`; never a blanket add.
- **A failure is never a clean result.** A review that errors or covers less than its scope, a failing
  `gh` or `git` command, a check that cannot run: each is reported as what it is, never as "no findings"
  or "passed". **A check you did not run is not a check that passed.**

## Severity

`CONVENTIONS.md`, *Severity scale*: Critical, High, Medium, Low, Very Low; the report uses these words
only. **`/code-review`** findings are graded by what they describe, not by label: `important` is at least
Medium, a `nit` gets the level its content deserves, a broken written rule is Medium, and `pre_existing`
is reported only. **A toolkit reviewer's** own label maps by name (`HIGH` is High), and the session
regrades it while confirming (step 5).

## Step 1 — Resolve the scope

Per repository, the session's own paths: steps 1–4 of `verify-changes/SKILL.md`, *Resolve staging set*
— paths created, edited or deleted this session, plus paths the user tied to the work, intersected with
what `git status` shows dirty; **secrets (`.env*`, `*.pem`, `*.key`, `*credentials*`, `*secret*`)
excluded unless the user says yes**; unclear membership listed and asked — **plus** every path in a
commit this session made (`git show --pretty=format: --name-only <sha>`, once per commit). A committed
file stays the session's own. **Nothing in scope in any repository → say so and stop**, unless arguments
name PRs: then go on with those.

## Step 2 — Resolve the open PRs, their checkouts and the change

1. **Pick the PRs.** Those the arguments name and no others (naming one asks for its fixes too: its
   `<pr-paths>` below are own paths, bar any dirty path outside step 1's scope, which is a peer's);
   with none named, every PR this session opened or pushed to. Unclear which → list the candidates and
   ask. Keep a PR only where `gh pr view <n> --json state` succeeds and prints `OPEN`. Another state →
   dropped, and named in the report; a failing `gh` → *not reviewed: gh failed*, with its error. A repo
   whose bare `gh` resolves elsewhere gets `--repo <owner>/<repo>`, from its remote, on every call.
2. **Fetch its branch and find its checkout.** `gh pr view <n>`, with `--json` and the fields
   `headRefName,headRepositoryOwner,headRepository,baseRefName`, gives `<branch>` and `<base>`. `<remote>`
   is the remote whose URL names the head repository, `<base-remote>` the one naming the repository `gh`
   resolved (either missing → ask). The checkout is the worktree holding `<branch>` (`git worktree list`),
   else, after the first fetch below, a new one per the convention in the project's `AGENTS.md` /
   `CLAUDE.md`; **none declared → ask**. In that checkout:

   ```bash
   git fetch <remote> +refs/heads/<branch>:refs/remotes/<remote>/<branch>
   git log --oneline HEAD..<remote>/<branch>   # any line: the remote holds commits this checkout lacks
   git fetch <base-remote> +refs/heads/<base>:refs/remotes/<base-remote>/<base>
   git merge-base <base-remote>/<base> HEAD    # prints <merge-base>
   git diff --name-only <merge-base> HEAD      # these, plus own dirty paths there: <pr-paths>
   ```

   Commits the checkout lacks (*remote differs*), a failing command, an empty `<merge-base>` or an empty
   `<pr-paths>` → report it; that PR's checkout is not reviewed, fixed, committed or pushed.
3. **The change** in a **PR checkout**, one whose PR passed 1 and 2, is `git diff <merge-base> -- <pr-paths>`.
   In a **no-PR checkout**, one with own paths and no PR kept in 1 (the arguments may leave its PR out), it
   is `git diff <start> -- <own paths>`; `reviewer-prompt.md`, *The placeholders*, defines `<start>`.
4. **Unchanged since a clean review → not reviewed**; the report says so, and that `again` forces a
   review. Only a PR checkout can be skipped, and only when all of this holds: the arguments do not
   include `again`; no own path is dirty; the file `plan-code-review.clean` in its git directory
   (`git rev-parse --absolute-git-dir`) holds, on one line, the sha `git rev-parse HEAD` prints and the
   `<merge-base>` just resolved; and the first field of `git ls-remote <remote> refs/heads/<branch>` is
   that same sha.

## Step 3 — First look

Per checkout, where `/code-review` exists: `/code-review high <target> --max-findings all --include-nits`.
The target is **the branch**, when all the work under review is committed, on a branch other than the
default; **the current diff** (no target), when none of it is committed and every dirty path is the
session's own; **otherwise each own path**, one run per path, deleted ones left to round 1. Its findings
join round 1's. It is never a round, an empty list never means clean, and an error is noted and passed over.

## Step 4 — Round 1

1. **Snapshot the tree**: `git status --porcelain`, and `git diff HEAD | git hash-object --stdin`.
2. **Dispatch the reviewers in parallel**, each fresh, read-only and on the **strong** tier, its model
   set explicitly (`CONVENTIONS.md`, *Model tiers*):

   | Reviewer | Runs | Who |
   | --- | --- | --- |
   | Error handling | always | the toolkit's `silent-failure-hunter` |
   | Tests | always | the toolkit's `pr-test-analyzer` |
   | General | always | the toolkit's `code-reviewer` |
   | Comments | when the change adds or edits comments, docstrings or documents | the toolkit's `comment-analyzer` |
   | Types | when the change adds or changes a type, class, schema or interface | the toolkit's `type-design-analyzer` |
   | Project fit | when the change has code (`PROJECT-FIT.md`, *When it applies*) | our prompt, `{pass}` = `fit` |
   | Security | when [SECURITY-REVIEW.md](../plan-shared/SECURITY-REVIEW.md), *When it runs*, applies | our prompt, `{pass}` = `security` |

   Every toolkit reviewer gets the checkout, the diff command and the file list, and is told to review
   all of it, to read in full a new file the diff does not show, to change nothing, and to list the
   files it covered. Ours gets its prompt filled in, as `reviewer-prompt.md` says.
3. **Check each reply**, ours by *Checking the reply* in `reviewer-prompt.md`. One that does not show
   which files it covered is retried once, then reported as *review failed* for that reviewer.
4. **Compare the snapshot.** Any difference means files changed during the review: list them, and ask
   before keeping or committing any of them.

## Step 5 — Confirm, then fix

1. **Confirm each finding at Low or above before fixing it.** Open the cited lines and look for the
   guard, test or caller that would refute it; for a claim about behaviour at Medium or above, run the
   read-only command or existing test the finding names. Give it one outcome: **real** (fixed); **wrong**
   (quote the line or output that refutes it; for security, the check that stops the attack); **kept on
   purpose** (only where a written project rule or the user's recorded decision says so, quoted); or
   **reported only** (a peer's path, another service or repository, a problem the change did not cause).
   A finding ruled wrong or kept is not raised again in later rounds.
2. **Fix the real ones** on own paths, by *Fixing* in `PROJECT-FIT.md` and in `SECURITY-REVIEW.md` for
   those two kinds. A file a fix adds or edits joins the next round's diff command and file list.
3. **Run the repository's own checks**, fixes or none, as its `AGENTS.md` / `CLAUDE.md` / build config
   names them; none named → say so. A failing check is fixed like a finding. One that cannot run only
   because dependencies are not installed → ask the user once for that install; any other cause, a no,
   or nobody to answer → *not run*, with the reason.

## Step 6 — Rounds 2 and 3

- **Round 2 runs only when round 1 led to a fix at Low or above**: one reviewer on our prompt, `{pass}` =
  `recheck`, plus the error-handling and test reviewers once more on the whole change. **Round 3 runs
  only when round 2 led to such a fix**, and is one `recheck` reviewer. Each goes through steps 4 and 5
  like round 1, but a Low+ finding first raised in round 3 is confirmed and listed as *open*, not fixed.
- **`{findings}` for a `recheck`** is the earlier round's real findings in one list, renumbered F1, F2, ….
- **A `NOT ADDRESSED` answer leaves that finding open at its earlier severity**, though the reply's
  `Totals` line does not count it: fix it again where a round remains, carry it into the next round's
  `{findings}`, and list it as *open* after the last round.
- **After the last round, fix the Very Lows once**, on own paths, with no re-review, and run the checks
  once more. A check that turns red → revert those fixes (one at a time, to find the culprit), report
  the finding, and run the checks again; that run is the *last check run*.
- **Stuck** means only this: the last check run left a check red or *not run*, or round 1 gave no usable
  review. A finding still open after the last round is listed as *open* and does not make a checkout stuck.

## Step 7 — Commit and push

For each PR checkout reviewed, commit the session's own uncommitted paths and the fixes, then push, per
`COMMIT-AND-PUSH.md`. A stuck one commits and pushes nothing. **In a no-PR checkout nothing is committed
or pushed**: its fixes stay uncommitted, listed by path in the report.

**Then record a clean review**: write `git rev-parse HEAD` and `<merge-base>`, on one line, into that PR
checkout's `plan-code-review.clean` (step 2) when the push was confirmed, or there was nothing to push and
the remote equals `HEAD`; every reviewer ran; nothing at Low or above is open; and the last check run
passed. A no-PR checkout never gets the file. If it cannot be written, say nothing.

## Step 8 — Report

Per checkout:
- **the cycle log**, a table with a row per round: Round, Low+ found, Fixed, Checks;
- **the findings table**, a row per reviewer, first look too: Found, Real, Wrong, Kept, Reported only, Open;
- **every finding ruled wrong or kept**, with its evidence, and those still **open** after the last round;
- **a project-fit line**: copies merged, patterns fixed, outside files edited, what was only reported;
- **a security line**: which trigger applied and what was found, or why the reviewer did not run;
- **each check by name** with its result: passed, red, or not run and why;
- **the push of a PR checkout**, with the PR's URL: the sha `ls-remote` confirmed, *pushed, unconfirmed* or
  *remote differs* with both shas, *nothing to push*, or *not pushed* with the reason;
- **anything stuck, dropped, skipped, failed or not reviewed**, with the reason;
- that `/code-review` keeps its settings (`high`, `--max-findings all`, `--include-nits`) for later runs.

## Hosts without the toolkit's reviewers

Always Cursor, Codex and OpenCode, and a Claude Code without the plugin. One reviewer on our prompt with
`{pass}` = `general` replaces the error-handling, test, general, comment and type reviewers; round 2 is the
`recheck` reviewer alone; the first look is skipped where `/code-review` is absent. The rest is the same.

## Example

One open PR, two files edited, part committed. The first look lists a nit; round 1 adds a swallowed error
(Medium) and a copied date parser (Low). Those two are confirmed and fixed, and the checks pass. Round 2
finds both `ADDRESSED` and nothing new. The nit is fixed, the checks pass, one push is confirmed.
