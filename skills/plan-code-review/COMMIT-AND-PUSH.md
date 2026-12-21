# Commit and push — the session's work on a PR's branch

Read by `plan-code-review` at step 5, to commit and push pass 1's work, and at step 7, to commit and
push pass 2's fixes. Everything here runs in the checkout step 5 found.

## Following the project's own rules

The skill hard-codes no project's conventions. Before any commit, read the project's `AGENTS.md` /
`CLAUDE.md` for the commit subject rule, the branch rule and anything forbidden in a commit message,
and obey them. A repository that names no rule gets a plain subject.

REWI is a case the skill must satisfy:

- every commit subject starts `REWI-<N>`, `<N>` taken from the PR's branch or title;
- no commit on `main`, and the checkout's branch must be the ticket's: on any other branch, stop and
  ask, never switch it;
- no AI attribution: no `Co-Authored-By` trailer, no "Generated with" or "Made with" credit;
- before each commit, the changed lines are searched for `§`, `row `, `R` followed by digits and `D`
  followed by digits. Each hit that refers to a plan is rewritten in plain words before committing; a
  hit that is ordinary code or prose (an `R2` bucket, a `D3` import) stays.

## Commit

- **By explicit path, under the subject rule**: `git add -- <paths>`, then
  `git commit --only -- <paths>`, `<paths>` being own paths only — at step 5 the session's own
  uncommitted ones, at step 7 those pass 2's fixes changed.
- **No changed own path → no commit.** `--only` with no path is an error, not an empty commit.
- **A hook that rejects the commit** is fixed like a failing check; never `--no-verify`.
- **A ticket key the rule needs** that the PR's branch and title do not give → resolve it through the
  tracker, or stop and ask. Never guess one.

## Push

**Push only when all of this holds**: the PR is open, that pass's review ran, or had nothing of
this PR to review (never *review failed*), and neither the PR nor its checkout is *stuck* in that
pass or an earlier one, as SKILL.md step 3 defines it. Otherwise push nothing, and report *not
pushed* with the reason.

The procedure below runs once per pass. **A "stop and ask" or "stop and report" during the step 5
push** is put into the step 8 report and stops only that PR: it gets no pass 2, and the other PRs
carry on, so the push never waits mid-way on an answer. During the step 7 push it stays a stop and
ask.

1. **The remote**: `<remote>` is the remote whose URL names the head `<owner>/<repo>` step 5 read.
   **None → stop and ask; push nothing.** Not `@{u}`: worktree branches often have no upstream set.
2. **Fetch and compare**, `<sha>` being the full `git rev-parse` of the session's last commit on
   `<branch>`, never the short form `--oneline` prints:

   ```bash
   git fetch <remote> +refs/heads/<branch>:refs/remotes/<remote>/<branch>
   git log --oneline <remote>/<branch>..<sha>
   ```

   A failing command → stop and report. Every commit listed must be one this session made. **Any other
   → stop and ask; push nothing.** None listed, or no session commit on that branch → nothing to push;
   the report says so. **At step 5, nothing to push still compares GitHub with the checkout**: the
   first field `git ls-remote <remote> refs/heads/<branch>` prints must equal `git rev-parse HEAD`.
   Any other value → stop and report *remote differs*, with both shas.
3. **Push the sha, never a moving `HEAD`**: `git push <remote> <sha>:<branch>`, the sha pasted in as
   literal text. Never a shell variable: an empty one turns the push into `:<branch>`, a delete. Never
   force, merge or comment. **A rejected push → stop and report**; never pull, rebase or retry.
4. **Verify**: the first field `git ls-remote <remote> refs/heads/<branch>` prints (before the tab)
   equals `<sha>`. Anything else → stop and report *pushed, unconfirmed*, with both shas. At step 5,
   `git rev-parse HEAD` must equal `<sha>` too; otherwise stop and report *remote differs*.
