---
name: plan-code-review
description: >-
  Reviews the code this session wrote, always, and the open pull requests it opened or
  pushed to; arguments choose the PRs, or the guides to run alone. One loop per checkout:
  independent reviewers, one guide each, read the whole change for general correctness,
  error handling and tests; comment, type, project-fit, security, database and
  infrastructure reviewers join when the change needs them. The session confirms each
  finding against the code, fixes the real ones at Low or above on its own paths, runs the
  repository's own checks and reviews again after fixes, four rounds at most, then fixes
  the Very Lows once. On a reviewed PR's branch it commits the work and the fixes under the
  project's commit rules and pushes once, at the end, only when the checks pass. It skips a
  PR unchanged since a clean review unless told "again", and never merges, force-pushes or
  comments. Use when the user invokes /plan-code-review, or asks to review and fix the
  session's code and its open pull requests before handing them over.
disable-model-invocation: true
argument-hint: "[again] [optional PR numbers or URLs] [optional guide names]"
---

# Plan code review — the session's code and its open PRs, in one loop

Each checkout holding the session's work or one of its open pull requests is reviewed as a whole, fixed by
the session, checked, and reviewed again only where fixes were made. **This skill resolves no plan**: its
scope is the session's own work, never a plan's rows, so the plan ladder in
[CONVENTIONS.md](../plan-shared/CONVENTIONS.md) does not apply; its severity scale and model tiers do. On
Codex, OpenCode or Cursor, read [HOSTS.md](../plan-shared/HOSTS.md) before step 1. The reviewers' prompt is
[reviewer-prompt.md](reviewer-prompt.md); [COMMIT-AND-PUSH.md](COMMIT-AND-PUSH.md) is for step 7.
`<skill dir>` is `${CLAUDE_SKILL_DIR}`, or this file's own folder where that is unset.

**Arguments:** `again`, PR numbers or URLs, and guide names: a reviewer in step 3's table, or `backend` or
`ui`, which mean the general reviewer with that guide. **With guide names only those reviewers run**,
whatever their triggers say; findings are fixed, committed and pushed as usual.

## Hard rules

- **Own paths only.** The session edits, stages and commits only paths in its own scope (step 1; for a
  PR named by argument, step 2). A finding in a peer's path is reported, never fixed
  (`shared-state-between-agents.md`). One exception, in [PROJECT-FIT.md](../plan-shared/PROJECT-FIT.md),
  *Fixing*: a project-fit fix may edit a clean existing file in the same service or package. That file
  then counts as an own path, for the commit too.
- **A reviewer never writes.** The prompt forbids it, and step 4 compares the tree before and after.
- **Invoking this skill is the user's ask to push the session's commits on each reviewed PR's branch, once, at
  the end** — sha-pinned, to that PR's own head branch, only as `COMMIT-AND-PUSH.md` allows. It is never
  an ask to merge, force-push, comment on a PR, or reply to a review. That push replaces the `@{u}` push
  procedure and the no-upstream row of [STOPS.md](../plan-shared/STOPS.md) for this push only; STOPS.md
  governs every other gated action, unchanged.
- **Never switch a shared checkout's branch.** Review a PR where its branch lives, or in a new worktree.
- **Commit by explicit path**: `git add -- <paths>`, then `git commit --only -- <paths>`; never a blanket add.
- **A failure is never a clean result.** A review that errors or covers less than its scope, a failing
  `gh` or `git` command, a check that cannot run: each is reported as what it is, never as "no findings"
  or "passed". **A check you did not run is not a check that passed.**

## Severity

`CONVENTIONS.md`, *Severity scale*: Critical, High, Medium, Low, Very Low; the report uses these words only.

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
3. **Look for overlap with the base.** `git diff --name-only <merge-base> <base-remote>/<base> -- <pr-paths>`
   lists the PR's files that also changed there since. Then `gh pr view <url> --json mergeable`: report
   `CONFLICTING` and go on with the review; `UNKNOWN`, or a `gh` that fails here, is *not checked*.
4. **The change** is everything from `<start>` to the working tree in the paths under review. In a **PR
   checkout**, one whose PR passed 1 and 2, `<start>` is `<merge-base>` and the paths are `<pr-paths>`; a
   peer's uncommitted edit to one of them is reviewed, and findings in it are reported, not fixed. In a
   **no-PR checkout**, one with own paths and no PR kept in 1 (the arguments may leave its PR out), the
   paths are the own paths and `<start>` is the parent of the session's first commit on the current branch;
   the empty tree (`git hash-object -t tree /dev/null`) when that is a root commit; `HEAD` when it made none.
5. **Unchanged since a clean review → not reviewed**; the report says so, and that `again` forces a review.
   Only a PR checkout is skipped, and only when the arguments hold no `again` or guide name and do not name
   this PR; no own path is dirty; the first field of `git ls-remote <remote> refs/heads/<branch>` is the sha
   `git rev-parse HEAD` prints; and this host's clean record, `plan-code-review.<host>.clean`, matches that
   sha, the `<merge-base>` and this version of the skill (`COMMIT-AND-PUSH.md`, *Clean record*).

## Step 3 — Prepare the input

1. **Write one `--about` file per checkout**, outside it and `<out>`: the base as `<base-remote>/<base>`, not
   `<base>`; the overlapping files; the PR's title and description; the ticket's text if the session has it;
   or `no PR`. In each checkout and round, **leave out paths found neither at `<start>` nor in the working
   tree** (none left → nothing to review); run the script once, `<out>` being a new, empty `mktemp -d` folder:

   ```bash
   bash "<skill dir>/scripts/review-input.sh" --repo . --base <start> --out <out> --about <file> -- <paths>
   ```

   `--skip <glob>`, before the `--`, is for lock and generated files only. A non-zero exit → report why: in
   round 1 the checkout is not reviewed, fixed, committed or pushed; later, the round is *review failed*.
2. **Choose the reviewers.** *Named* means the script printed `guide <name>: <trigger>`. The session
   may add a reviewer or a guide, never drop one. Each repository gets its own set, never one for several.

   | Reviewer | Runs | Guide |
   | --- | --- | --- |
   | `general` | always | `guides/general.md`, with `guides/backend.md` and `guides/ui.md` when named |
   | `errors`, `tests` | always | `guides/errors.md`, `guides/tests.md`, one each |
   | `comments` | when comments, docstrings or documents change | `guides/comments.md` |
   | `types` | when a type, class, schema or interface changes, or a function that parses or computes a value | `guides/types.md` |
   | `database`, `infra` | each when named | `guides/database.md`, `guides/infra.md`, one each |
   | `fit` | when the change has code (*When it applies*) | [PROJECT-FIT.md](../plan-shared/PROJECT-FIT.md) |
   | `security` | when its *When it runs* applies | [SECURITY-REVIEW.md](../plan-shared/SECURITY-REVIEW.md) |

## Step 4 — Round 1

1. **Snapshot the tree**: `git status --porcelain`, and `git diff HEAD | git hash-object --stdin`.
2. **Dispatch every chosen reviewer**, model and effort set, by *How to dispatch* in `reviewer-prompt.md`.
3. **Save each reply verbatim** to a file outside the checkout and `<out>`, and run
   `review-input.sh --check <out> <reply file>` on it, then *Checking the reply* in `reviewer-prompt.md`. One
   that fails either is retried once, then reported as *review failed* for that reviewer.
4. **Compare the snapshot.** List any file changed during the review; ask before keeping or committing it.

## Step 5 — Confirm, then fix

1. **Confirm each finding at Low or above before fixing it.** Open the cited lines and look for the
   guard, test or caller that would refute it; for a claim about behaviour at Medium or above, run the
   read-only command or existing test the finding names. Give it one outcome: **real** (fixed); **wrong**
   (only with a quoted line or output that covers its exact input; for security, the check that stops the
   attack; when only the example is wrong, test the defect with another); **kept on purpose** (only with the
   user's words or a written project rule, quoted, that covers this case); or **reported only** (a peer's
   path, another service or repository, a problem the change did not cause).
2. **Dispute before dismissing.** Findings ruled wrong or kept that were reported at Medium or above, or are
   about security, go to one `dispute` reviewer, all together, once per round. **Its answer holds**: one that
   `STANDS` is real and is fixed. It cannot run → they stay *open*. Others dismissed are not raised again.
3. **Search the same service for each real defect's twins**: fix those in the change, report those outside it.
4. **Fix the real ones** on own paths, by *Fixing* in `PROJECT-FIT.md` and in `SECURITY-REVIEW.md` for
   those two kinds. A file a fix adds or edits joins the next round's paths.
5. **Run the repository's own checks**, fixes or none, as its `AGENTS.md` / `CLAUDE.md` / build config
   names them; none named → say so. A failing check is fixed like a finding. One that cannot run only
   because dependencies are not installed or a service it needs is not running → ask the user once, for
   exactly that; any other cause, a no, or no answer → *not run*, with the reason. A question the tool
   cancels, or tells the session to answer by assumption, counts as no answer. After the last check run,
   stop whatever the user allowed to be started for the checks, unless the user said to leave it.

## Step 6 — Rounds 2 to 4

A later round runs only when the one before led to a fix at Low or above: steps 3 (the input), 4 and 5.

- **Round 2:** a `recheck`, plus `errors` and `tests` on the whole change (in a guide-name run, only those
  named). **Round 3:** a `recheck`. **Round 4:** a `recheck` of round 3's fixes only; what it still finds is
  confirmed and listed as *open*, not fixed. **There is no round 5.**
- **A `NOT ADDRESSED` finding stays open**: fix it again where a round remains, else list it as *open*.
- **Two fixes to one function that each draw the same kind of finding end the fixing of it**: leave the
  finding *open*, and ask the user in the report for a real sample or a simpler rule.
- **After the last round, fix the Very Lows once**, on own paths, with no re-review, and run the checks
  once more. A check that turns red → revert those fixes (one at a time, to find the culprit), report
  the finding, and run the checks again; that run is the *last check run*.
- **Stuck** means only this: the last check run left a check red or *not run*, or round 1 gave no usable
  review. A finding still open after the last round is listed as *open* and does not make a checkout stuck.

## Step 7 — Commit and push

For each PR checkout reviewed, commit the session's own uncommitted paths and the fixes, then push, per
`COMMIT-AND-PUSH.md`. A stuck one commits and pushes nothing. **In a no-PR checkout nothing is committed
or pushed**: its fixes stay uncommitted, listed by path in the report. **Last, write or
delete the clean record** of each PR checkout reviewed, stuck ones too: `COMMIT-AND-PUSH.md`, *Clean record*.

## Step 8 — Report

Always in the chat, and in this form too inside another skill, whatever its own report format. Per checkout:
- **the cycle log**, a table with a row per round: Round, Low+ found, Fixed, Checks;
- **the reviewer table**, a row per reviewer: Parts read, Found, Real, Wrong, Kept, Reported only, Open;
- **the guides**: which ran and what triggered each, which did not and why, and every skipped file;
- **every finding ruled wrong or kept**, with its evidence and the dispute answer, and those still **open**;
- **questions for the user**, exposures the security reviewer raised included;
- **a project-fit line**: copies merged, patterns fixed, outside files edited, what was only reported;
- **a security line**: which trigger applied and what was found, or why the reviewer did not run;
- **overlap with the base**: the files, and GitHub's answer on conflicts or *not checked*;
- **each check by name** with its result: passed, red, or not run and why;
- **the push of a PR checkout**: the PR's URL, the sha and the outcome, in the words of `COMMIT-AND-PUSH.md`;
- **anything stuck, dropped, skipped, failed or not reviewed**, with the reason.
