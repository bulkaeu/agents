# Commit and push — the session's work on a PR's branch

Read by `plan-code-review` at step 5.2, to commit the session's own uncommitted paths before pass 2,
and at step 6, to commit pass 2's fixes and push. Everything here runs in the checkout step 5.1 found.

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
  `git commit --only -- <paths>`, `<paths>` being own paths only — at step 5.2 the session's own
  uncommitted ones, at step 6 those pass 2's fixes changed.
- **No changed own path → no commit.** `--only` with no path is an error, not an empty commit.
- **A hook that rejects the commit** is fixed like a failing check; never `--no-verify`.
- **A ticket key the rule needs** that the PR's branch and title do not give → resolve it through the
  tracker, or stop and ask. Never guess one.

## Push

**Push only when all of this holds**: the PR is open, pass 2's review ran (never *review failed*), and
neither the PR nor its checkout is *stuck* (SKILL.md step 3: no finding at Low or above left, and every
named check ran and passed in the last check run, the one after the Very Low fixes). Otherwise push
nothing, and report *not pushed* with the reason.

1. **The remote**: `<remote>` is the remote whose URL names the head `<owner>/<repo>` step 5.1 read.
   **None → stop and ask; push nothing.** Not `@{u}`: worktree branches often have no upstream set.
2. **Fetch and compare**, `<sha>` being the full `git rev-parse` of the session's last commit on
   `<branch>`, never the short form `--oneline` prints:

   ```bash
   git fetch <remote> +refs/heads/<branch>:refs/remotes/<remote>/<branch>
   git log --oneline <remote>/<branch>..<sha>
   ```

   A failing command → stop and report. Every commit listed must be one this session made. **Any other
   → stop and ask; push nothing.** None listed, or no session commit on that branch → nothing to push;
   the report says so.
3. **Push the sha, never a moving `HEAD`**: `git push <remote> <sha>:<branch>`, the sha pasted in as
   literal text. Never a shell variable: an empty one turns the push into `:<branch>`, a delete. Never
   force, merge or comment. **A rejected push → stop and report**; never pull, rebase or retry.
4. **Verify**: the first field `git ls-remote <remote> refs/heads/<branch>` prints (before the tab)
   equals `<sha>`. Anything else → stop and report.
