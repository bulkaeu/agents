---
name: plan-code-review
description: >-
  Reviews the code this session wrote, in two passes, and fixes what they find.
  Pass 1 runs /code-review at high depth on the session's own changes in each
  repository; pass 2 runs /pr-review-toolkit:review-pr on each open pull request
  the session opened or pushed to. The session fixes every finding at Low or above
  on its own paths, runs the repository's own checks, re-reviews up to three
  rounds, fixes the Very Lows once, then commits PR fixes under the project's
  commit rules and pushes them to the PR's own branch. It never merges, force-pushes
  or comments. Use when the user invokes /plan-code-review, or asks to review and
  fix the session's code and its open pull requests before handing them over.
disable-model-invocation: true
argument-hint: "[optional PR numbers or URLs]"
---

# Plan code review — the session's own code, then its open PRs

Two reviews, one loop each: the session's own changes first, then every open pull request it opened
or pushed to. Each pass is reviewed, fixed by the session, checked and re-reviewed until nothing at
Low or above remains. **This skill resolves no plan**: its scope is the session's own work, never a
plan's rows, so the plan ladder in [CONVENTIONS.md](../plan-shared/CONVENTIONS.md) does not apply.
That file still owns the severity scale and the model tiers used here.

## Hard rules

- **Own paths only.** The session edits, stages and commits only paths in its own scope (step 1; for a
  PR named by argument, step 4). A finding in a peer's path is reported, never fixed
  (`shared-state-between-agents.md`).
- **Review, never let a reviewer write.** `/code-review` runs without `--fix` and without `--comment`.
  `review-pr` runs with the five reviewing aspects and never `simplify` or `all`: both start
  `code-simplifier`, an agent that edits code.
- **Invoking this skill is the user's ask to push PR fixes** — sha-pinned, to that PR's own head branch,
  carrying only this session's commits (step 6). It is never an ask to merge, force-push, comment on a
  PR, or reply to a review. `third-party-skills.md` governs the plugin; `STOPS.md` in
  [plan-shared](../plan-shared/STOPS.md) governs every other gated action, unchanged.
- **Never switch a shared checkout's branch.** A PR is reviewed where its branch already lives (step 5).
- **Commit by explicit path**: `git add -- <paths>`, then `git commit --only -- <paths>`; never a blanket add.
- **A check you did not run is not a check that passed.** The report names each check and its result.

## Severity

`CONVENTIONS.md`, *Severity scale*: Critical, High, Medium, Low, Very Low. `/code-review` reports on
that scale. The toolkit's critical issues are Critical, its important issues Medium, its suggestions
Low. The cycle log uses the scale's words only.

## Step 1 — Resolve the scope

Per repository, the session's own paths: the dirty-path rule of `verify-changes/SKILL.md`, *Resolve
staging set* (paths created, edited or deleted this session, plus paths the user tied to the work,
intersected with what `git status` shows dirty; unclear membership listed and asked), **plus** every
path in a commit this session made:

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

- **the branch**, when the session's work there is committed on a branch other than the default;
- **the current diff** (no target), when it is uncommitted and every dirty path is the session's own;
- **otherwise each own path**, as a path target, one run per path.

## Step 3 — Fix pass 1's findings

- **Fix each finding at Low or above** yourself, on own paths only; one in a peer's path is reported.
- **Run that repository's own checks**, as its `AGENTS.md` / `CLAUDE.md` / build config names them.
  A failing check is fixed like a finding.
- **Re-review** (step 2) until no finding at Low or above remains — **three rounds at most**. Past
  three, stop and report the stuck findings with their locations.
- **Then fix the Very Lows once**, with no re-review.

## Step 4 — Resolve the open PRs

- **Arguments given:** the PR numbers or URLs they name, and nothing else. Naming a PR asks for its
  fixes too: files its commits change (`git diff --name-only <merge-base> HEAD`, step 5) are own paths
  for pass 2, bar any still dirty after step 5.2's commit — a peer's; their findings are reported.
- **Otherwise:** every PR this session opened or pushed to, kept where
  `gh pr view <n> --json state` reports `OPEN`.
- **Unclear** which PRs are the session's → list the candidates and ask.
- A repo whose bare `gh` resolves elsewhere gets `--repo <owner>/<repo>`, from its remote, on every call.

No open PR → skip to step 7.

## Step 5 — Pass 2: review each PR

1. **Find the checkout.** The worktree already holding the PR's head branch (`git worktree list`);
   else create one per the project's declared worktree convention in its `AGENTS.md` / `CLAUDE.md`.
   **None declared → ask.** Never switch a shared checkout's branch to reach the PR.
2. **Commit first.** Read the project's rules (*Following the project's own rules*), then commit the
   session's own uncommitted paths (step 1) there, by explicit path, under its subject rule: checked in
   pass 1 or earlier edits on that branch, so pass 2 reviews, and step 6 pushes, a checked state.
3. **Resolve the base, never the local branch**: `gh pr view <n> --json baseRefName` gives `<base>`;
   `git fetch <base-remote> <base>`, `<base-remote>` being the remote whose URL names the
   `<owner>/<repo>` `gh` resolved in step 4 (none → stop and ask); then `<merge-base>` =
   `git merge-base <base-remote>/<base> HEAD`, and `<pr-paths>` = `git diff --name-only <merge-base> HEAD`
   plus the session's own dirty paths there.
4. **Note `git status --short`**, then **check that the command exists** and run, in that checkout:

   ```text
   /pr-review-toolkit:review-pr code tests errors comments types
   ```

5. **Compare `git status --short`.** Any difference means the toolkit changed files: list them and ask
   before keeping or committing any of them.
6. **Check the coverage** (*Known gap* below).

## Step 6 — Fix pass 2's findings, commit and push

1. **Fix, check, re-review** exactly as step 3: Low and above in the loop, three rounds at most, own
   paths only, the repository's own checks after each round, the Very Lows once at the end.
2. **Commit by explicit path** under the subject rule: `git add -- <paths>`, then
   `git commit --only -- <paths>`, `<paths>` being the own paths pass 2's fixes changed.
3. **Read the head from the PR**: `gh pr view <n> --json headRefName,headRepositoryOwner,headRepository`
   gives `<branch>`, and `<remote>` is the remote whose URL names that head `<owner>/<repo>`. **None
   → stop and ask; push nothing.** Not `@{u}`: bulkaeu-style worktree branches leave it unset.
4. **Fetch and compare**, `<sha>` being the session's last commit on that branch:

   ```bash
   git fetch <remote> <branch>
   git log --oneline <remote>/<branch>..<sha>
   ```

   Every commit listed must be one this session made. **Any other → stop and ask; push nothing.**
   **None listed, or no session commit on that branch → push nothing.**
5. **Push the sha, never a moving `HEAD`**: `git push <remote> <sha>:<branch>`; never force, merge or comment.
   **A rejected push → stop and report**; never pull, rebase or retry.

## Step 7 — Report

One cycle log per pass, per repository or PR:

| Round | Low+ found | Fixed | Checks |
| ----- | ---------- | ----- | ------ |
| 1     | …          | …     | …      |

Then, per pass: findings by severity, what was fixed, commits pushed (sha and PR URL), anything stuck
or not fixed with the reason, and which reviewer ran — the command, or the reviewer helper and why.
**Pass 1 fixes on a branch no open PR holds stay uncommitted**, listed by path for the user.

## Following the project's own rules

The skill carries no project's conventions. Before step 5 or 6 commits anything, read the project's
`AGENTS.md` / `CLAUDE.md` for the commit subject rule, the branch rule and anything forbidden in a
commit message, and obey them. A repository that names no rule gets a plain subject.

REWI is the case that must work:

- every subject starts `REWI-<N>`;
- no commit on `main`;
- before each commit, the changed lines are searched for plan references — `§`, `row ` followed by a
  number, `R` or `D` followed by digits. Each hit that refers to a plan is rewritten in plain words
  before committing; a hit that is ordinary code or prose (an `R2` bucket, a `D3` import) stays.

## Hosts without the two commands

Before each pass, check that the pass's command exists. Absent — always on Cursor, Codex and OpenCode,
or on a Claude Code without the plugin — dispatch **one reviewer helper** instead: an `Explore`
subagent (`explore` on Cursor and OpenCode, the `explorer` agent on Codex) on the **strong** tier, its
model set explicitly per `CONVENTIONS.md`, *Model tiers*, and [DISPATCH.md](../plan-build/DISPATCH.md)
§3, with [reviewer-prompt.md](reviewer-prompt.md) filled in, nothing added: `{pass}` (1 or 2), `{repo}`
(the checkout), `{diff}` (the read-only git command printing the change) and `{paths}` (the files under
review); its header says what fills each.

- **Pass 1:** correctness review of the named diff at high depth — logic errors, unhandled edge cases,
  broken callers, security at trust boundaries, data loss.
- **Pass 2:** the five aspects of step 5 — code, tests, error handling (silent failures), comments,
  type design — over `git diff <merge-base> -- <pr-paths>` (step 5), uncommitted fixes included.

Both return findings with file, line, severity on the scale above, and a quoted line as evidence.
Everything after the review — fixing, checks, rounds, commit, push — is identical on every host.

## Known gap

`review-pr` analyses the working-tree diff by default, which after step 5's commit is empty or partial.
So after each run, read the toolkit's summary: unless it names **every** file in `<pr-paths>` (step 5),
review that PR again through the reviewer helper above (`{pass}` 2), and say so in the report.

## Example

The session edited two files in one repository and pushed one commit to an open PR there.

1. Scope: the two dirty paths plus the commit's. Part committed, part dirty, so pass 1 runs
   `/code-review high <path> --max-findings all` per own path.
2. Round 1: one Medium, fixed, checks pass; round 2 is clean. One Very Low, fixed once.
3. Pass 2, in the worktree holding the PR's branch: the two paths are committed by path under the
   subject rule, then `review-pr` runs; `git status --short` is unchanged.
4. Two Lows fixed and committed by path; the fetch shows only this session's commits ahead;
   `git push origin <sha>:<branch>`. The report: two cycle logs, the pushed sha and PR URL.
