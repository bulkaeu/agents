---
name: plan-code-review
description: >-
  Reviews the code this session wrote, in two passes, and fixes what they find.
  Pass 1 runs /code-review at high depth on the session's own changes in each
  repository; pass 2 runs /pr-review-toolkit:review-pr on each open pull request
  the session opened or pushed to, or only on the PRs named as arguments. The
  session fixes every finding at Low or above on its own paths, runs the
  repository's own checks and reviews up to three rounds in all, then fixes the
  Very Lows once. On each PR branch it commits the session's work and fixes under
  the project's commit rules and pushes them to the PR's own branch after each pass,
  only when that pass's checks pass, so pass 2 reviews pass 1's fixes. It never
  merges, force-pushes or comments. Use when the user invokes /plan-code-review,
  or asks to review and fix the session's code and its open pull requests before handing them over.
disable-model-invocation: true
argument-hint: "[optional PR numbers or URLs]"
---

# Plan code review — the session's own code, then its open PRs

Two reviews, one loop each: the session's own changes first, then every open pull request it opened
or pushed to. Each pass is reviewed, fixed by the session, checked and reviewed again until nothing at
Low or above remains or three rounds have run. **This skill resolves no plan**: its scope is the
session's own work, never a plan's rows, so the plan ladder in [CONVENTIONS.md](../plan-shared/CONVENTIONS.md)
does not apply. That file still owns the severity scale and the model tiers used here. Committing and
pushing on a PR's branch is in [COMMIT-AND-PUSH.md](COMMIT-AND-PUSH.md).

## Hard rules

- **Own paths only.** The session edits, stages and commits only paths in its own scope (step 1; for a
  PR named by argument, step 4). A finding in a peer's path is reported, never fixed
  (`shared-state-between-agents.md`).
- **Review, never let a reviewer write.** `/code-review` runs without `--fix` and without `--comment`.
  `review-pr` runs with the five reviewing aspects, never `simplify`, `all` or no aspects (the default
  is `all`): each can start `code-simplifier`, an agent that edits code.
- **Invoking this skill is the user's ask to push the session's commits on each PR's branch after each
  pass** — sha-pinned, to that PR's own head branch, only when its checks pass (`COMMIT-AND-PUSH.md`).
  It is never an ask to merge, force-push, comment on a PR, or reply to a review. That push replaces the
  `@{u}` push procedure and the no-upstream row of [STOPS.md](../plan-shared/STOPS.md) for this push
  only; STOPS.md governs every other gated action, unchanged, and `third-party-skills.md` the plugin.
- **Never switch a shared checkout's branch.** A PR is reviewed where its branch already lives, or in a
  new worktree per the project's convention (step 5).
- **Commit by explicit path**: `git add -- <paths>`, then `git commit --only -- <paths>`; never a blanket add.
- **A failure is never a clean result.** A review that errors or covers less than its scope, a failing
  `gh` or `git` command, a check that cannot run: each is reported as what it is, never as "no findings"
  or "passed". **A check you did not run is not a check that passed.**

## Severity

`CONVENTIONS.md`, *Severity scale*: Critical, High, Medium, Low, Very Low. The commands label findings
their own way; grade each finding on that scale, and the cycle log uses the scale's words only:

- `/code-review`: `important` is Medium, or higher when its failure is data loss, a breach or an
  outage; `nit` is Very Low. `pre_existing` is reported only: never fixed, never in the loop or the
  stuck count, since the change did not cause it (the helper does not report such findings at all).
- `review-pr`: the summary's critical issues are Critical, its important issues Medium, its suggestions
  (nice to have) Very Low. A toolkit agent's own label maps by name (`HIGH` is High); none is Medium.

## Step 1 — Resolve the scope

Per repository, the session's own paths: steps 1–4 of `verify-changes/SKILL.md`, *Resolve staging set*
— paths created, edited or deleted this session, plus paths the user tied to the work, intersected with
what `git status` shows dirty; **secrets (`.env*`, `*.pem`, `*.key`, `*credentials*`, `*secret*`)
excluded unless the user says yes**; unclear membership listed and asked — **plus** every path in a
commit this session made:

```bash
git show --pretty=format: --name-only <sha>   # once per commit this session made
```

A committed file stays the session's own. **Nothing in scope in any repository → say so and stop** —
unless arguments name PRs: then skip to step 4, since they ask for those PRs to be reviewed.

## Step 2 — Pass 1: review the session's code

Per repository in scope, check that `/code-review` exists (*Hosts without the two commands* below), then:

```text
/code-review high <target> --max-findings all
```

The target is:

- **the branch**, when **all** the session's work there is committed, on a branch other than the default;
- **the current diff** (no target), when none of it is committed and every dirty path is the session's own;
- **otherwise each own path**, as a path target, one run per path. Deleted paths go to the reviewer
  helper instead, `{paths}` holding only them (below): a path target cannot show a deletion.

**A round counts only when the review ran over its scope.** An error, or "no changes" while own paths
are in scope, is retried once, then reported as *review failed* — never as clean. `/code-review` keeps
`high` and `--max-findings all` for the user's later runs until `--max-findings default`; step 8 says so.

## Step 3 — Fix pass 1's findings

- **Fix each finding at Low or above** yourself, on own paths only; one in a peer's path is reported.
- **Run that repository's own checks**, as its `AGENTS.md` / `CLAUDE.md` / build config names them;
  none named → say so. A failing check is fixed like a finding. One that cannot run only because
  dependencies are not installed → ask the user once for that install; any other cause, a no, or nobody
  to answer → *not run*, with the reason.
- **Review again** (step 2) until no finding at Low or above remains — **three rounds at most, the
  first review included**.
- **Then fix the Very Lows once**, with no re-review, and run the checks once more. A check that turns
  red → revert those fixes (one at a time, to find the culprit), report the finding, and run the checks
  again; that run is the *last check run*.
- **Stuck**: when the loop ends with a finding at Low or above, a round ended as *review failed*, or the
  last check run left a check red or *not run*, that checkout is *stuck*. Report each, with its location.

## Step 4 — Resolve the open PRs

- **Arguments given:** the PR numbers or URLs they name, and nothing else. Naming a PR asks for its
  fixes too: files its commits change (`<pr-paths>`, step 6) are own paths for pass 2, bar any dirty
  path outside step 1's scope — a peer's; their findings are reported.
- **Otherwise:** every PR this session opened or pushed to.
- **Either way, keep a PR only where `gh pr view <n> --json state` succeeds and prints `OPEN`.** Another
  state → dropped, and named with its state in the report. A failing `gh` (auth, network, rate limit,
  wrong repository) → *not reviewed: gh failed*, with its error, in the report; never silently dropped.
- **Unclear** which PRs are the session's → list the candidates and ask.
- A repo whose bare `gh` resolves elsewhere gets `--repo <owner>/<repo>`, from its remote, on every call.

No open PR → skip to step 8.

## Step 5 — Commit and push pass 1

1. **Find each open PR's checkout**: `gh pr view <n> --json headRefName,headRepositoryOwner,headRepository`
   gives `<branch>`; the worktree holding it (`git worktree list`), else a new one per the project's
   declared convention in its `AGENTS.md` / `CLAUDE.md`; **none declared → ask**. Own dirty paths for
   this PR outside that checkout are reported and stay uncommitted.
2. **Commit**, per `COMMIT-AND-PUSH.md`, the session's own uncommitted paths (step 1) there, checked in
   pass 1 or earlier edits on that branch. **A checkout stuck in pass 1 commits and pushes nothing.**
3. **Push**, per that file, when the PR is open and its checkout is not stuck in pass 1. No new or
   unpushed session commit (so for a PR named by argument with nothing in step 1's scope) → nothing to
   push. A failing or rejected push, or a "stop and ask" (no remote names the head `<owner>/<repo>`, or
   the fetch lists a commit this session did not make) → that PR pushes nothing and gets no pass 2: it
   would review a stale PR, then push onto a branch it could not push. The reason or question goes
   into the step 8 report, so no run waits mid-way; the other PRs carry on.

## Step 6 — Pass 2: review each PR

**Pass 2 starts on a PR only once its remote holds pass 1's work** — step 5's `ls-remote` check printed
pass 1's sha, or there was nothing to push — so `review-pr` sees, locally and on GitHub, the branch with
pass 1's fixes. Exception: a checkout stuck in pass 1 gets pass 2 too, reported as lacking those fixes.

1. **Resolve the base, never the local branch**: `gh pr view <n> --json baseRefName` gives `<base>`, and
   `<base-remote>` is the remote whose URL names the `<owner>/<repo>` `gh` resolved in step 4 (none →
   stop and ask). Then:

   ```bash
   git fetch <base-remote> +refs/heads/<base>:refs/remotes/<base-remote>/<base>
   git merge-base <base-remote>/<base> HEAD    # prints <merge-base>
   git diff --name-only <merge-base> HEAD      # these, plus own dirty paths there: <pr-paths>
   ```

   A failing command, an empty `<merge-base>` or an empty `<pr-paths>` → stop that PR and report it.
2. **Snapshot the tree** — `git status --porcelain` and `git diff HEAD | git hash-object --stdin`, which
   changes when an already-dirty file's content does — then **check that the command exists** and run:

   ```text
   /pr-review-toolkit:review-pr code tests errors comments types
   ```

3. **Compare the snapshot.** Any difference means the toolkit changed files: list them and ask before
   keeping or committing any of them.
4. **Check the coverage** (*Known gap*, in `reviewer-prompt.md`).

## Step 7 — Fix pass 2's findings, commit and push

1. **Fix, check, review again** exactly as step 3: Low and above in the loop, three rounds at most, own
   paths only, the repository's own checks after each round, the Very Lows once at the end.
2. **Commit, then push**, per `COMMIT-AND-PUSH.md`. A PR stuck in pass 2, or whose checkout was stuck
   in pass 1, is committed and pushed nowhere.

## Step 8 — Report

One cycle log per pass, per repository or PR:

| Round | Low+ found | Fixed | Checks |
| ----- | ---------- | ----- | ------ |
| 1     | …          | …     | …      |

Then, per pass: findings by severity, what was fixed, which reviewer ran — the command, or the reviewer
helper and why — each check by name with its result (passed, red, or not run and why), and anything
stuck, dropped or not reviewed with the reason. Per PR, the URL and both pushes, pass 1's (step 5) and
pass 2's (step 7): each a sha `ls-remote` confirmed, *nothing to push*, or *not pushed* with the reason,
any question step 5 deferred and the local commits' shas. **Pass 1 fixes on a branch no open PR holds
stay uncommitted**, listed by path. Say that `/code-review` now keeps `high` and `--max-findings all`.

## Hosts without the two commands

Before each pass, check that the pass's command exists. Absent — always on Cursor, Codex and OpenCode,
or on a Claude Code without the plugin — a path deleted in pass 1 (step 2), or a `review-pr` run
that did not cover the PR (*Known gap* in [reviewer-prompt.md](reviewer-prompt.md)): dispatch **one
reviewer helper** on the **strong** tier, as that file's header says, and check its reply as it says.
Everything after the review is identical on every host.

## Example

1. Two files edited, one commit pushed to an open PR; part committed, part dirty, so pass 1 runs
   `/code-review high <path> --max-findings all` per own path. One Medium fixed; round 2 clean.
2. Step 5 commits both paths in the PR's worktree and pushes; `git ls-remote` prints the sha. Pass 2:
   a helper reviews the files `review-pr` missed; two Lows fixed and pushed. Report: both shas, the URL.
