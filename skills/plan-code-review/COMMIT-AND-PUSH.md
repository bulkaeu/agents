# Commit and push — the session's work on a PR's branch

Read by `plan-code-review` at step 7, to commit the session's work and the fixes together and push them
once; step 2 reads *Clean record* alone. Everything here runs in a PR checkout, as SKILL.md step 2 defines it.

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
  `git commit --only -- <paths>`, `<paths>` being own paths only: the session's own uncommitted ones
  and those the fixes changed. A *stuck* checkout (below) gets no commit.
- **The subject says what the commit changes**, for a reader who never saw the review. It names
  never a review pass, round or finding number.
- **No changed own path → no commit.** `--only` with no path is an error, not an empty commit.
- **A hook that rejects the commit** is fixed like a failing check; never `--no-verify`.
- **A ticket key the rule needs** that the PR's branch and title do not give → resolve it through the
  tracker, or stop and ask. Never guess one.

## Push

**Push only from a PR checkout that was reviewed and is not *stuck***, as SKILL.md step 6 defines it:
round 1 gave at least one usable review, and the last check run left no check red or *not run*.
Otherwise push nothing, and report *not pushed* with the reason. A finding still *open* after the last
round does not hold the push back: the report lists it.

**A "stop and ask" or "stop and report" below** goes into the step 8 report for that PR and stops only
that PR. The other PRs carry on, so the push never waits mid-way on an answer.

1. **The remote**: `<remote>` is the remote whose URL names the head repository, as in SKILL.md step 2.
   **None → stop and ask; push nothing.** Not `@{u}`: worktree branches often have no upstream set.
2. **Fetch and compare**, `<sha>` being the full `git rev-parse` of the session's last commit on
   `<branch>`, never the short form `--oneline` prints:

   ```bash
   git fetch <remote> +refs/heads/<branch>:refs/remotes/<remote>/<branch>
   git log --oneline <remote>/<branch>..<sha>
   ```

   A failing command → stop and report. Every commit listed must be one this session made. **Any other
   → stop and ask; push nothing.** None listed, or no session commit on that branch → nothing to push;
   the report says so. **Nothing to push still compares GitHub with the checkout**: the
   first field `git ls-remote <remote> refs/heads/<branch>` prints must equal `git rev-parse HEAD`.
   Any other value → stop and report *remote differs*, with both shas.
3. **Push the sha, never a moving `HEAD`**: `git push <remote> <sha>:<branch>`, the sha pasted in as
   literal text. Never a shell variable: an empty one turns the push into `:<branch>`, a delete. Never
   force, merge or comment. **A rejected push → stop and report**; never pull, rebase or retry.
4. **Verify**: the first field `git ls-remote <remote> refs/heads/<branch>` prints (before the tab)
   equals `<sha>`. Anything else → stop and report *pushed, unconfirmed*, with both shas.
   `git rev-parse HEAD` must equal `<sha>` too; otherwise stop and report *remote differs*.

## Clean record

The file `plan-code-review.<host>.clean` in the checkout's git directory (`git rev-parse --absolute-git-dir`),
`<host>` being `claude-code`, `codex`, `opencode` or `cursor`. It lets SKILL.md step 2 skip a PR that has not
changed since this host found it clean. It holds one line: the sha `git rev-parse HEAD` prints, the
`<merge-base>`, and the version of the skill, which is the three ids this prints:

```bash
git -C "<skill dir>" rev-parse HEAD:./ \
  HEAD:../plan-shared/SECURITY-REVIEW.md HEAD:../plan-shared/PROJECT-FIT.md
```

**Write it, after the push, only when all of this holds:**

- the push was confirmed, or there was nothing to push and the remote equals `HEAD`;
- the arguments held no guide name, and every chosen reviewer ran;
- nothing at Low or above is open, and the last check run passed;
- the command above printed three ids. Without them, no record is written and none matches.

**A run that reviewed the checkout and does not write the record deletes this host's old one**, whatever the
reason: a stuck checkout, an open finding, a guide-name run. Left in place, it would make the next run skip a
PR that is no longer clean. An old record that cannot be deleted is reported.

A no-PR checkout never gets one. If it cannot be written, say nothing.
