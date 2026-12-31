# Infrastructure and release guide

Whether the change can be released and taken back safely, and whether its infrastructure and pipeline files
do only what they should. A runbook on its own is enough to review. What a migration does to its tables is
the `database` reviewer's question; when and how it is applied belongs here.

## Questions

Start with the release. Write down the release and rollback steps that the change gives or needs, and walk
them one by one against the code, the switches and the default release workflow.

1. **Does each release step do what it says?** Open the script, switch or workflow it names. Look for a step
   that the default workflow has already done, does in another order, or never does.
2. **Does applying this migration also apply an earlier one?** Most tools apply everything still pending.
   List what is pending with it, and any that was being held back on purpose.
3. **Is each new setting or secret present in every environment before the code needs it?** Compare every
   environment's file, the deploy script and the code's default. What happens when it is missing?
4. **Is a queue left undrained?** Jobs queued by the old version meet the new code, and after a rollback
   the reverse. Look for a renamed job, a changed payload and a worker stopped with work waiting.
5. **Would the rollback stop the effect?** Turning a switch off may stop new work while queued emails still
   go out, a schedule still fires, or a second process still holds the old value.
6. **Can the code go back without the migration and settings going back too?** If not, the steps must give
   the order, and say what happens to data written in the meantime.
7. **Do the old and new versions overlap safely?** Check that readiness means able to serve, not only
   started, and that a stopping process finishes or returns its work.
8. **Does a rename destroy and recreate a resource?** In Terraform, a new name, a new module path or a switch
   from `count` to `for_each` needs a `moved` block, or the plan may replace the resource.
9. **Does a changed argument force a replacement of something that holds data or an address?** When an item
   leaves the middle of a counted list, which resources does the plan then change? Ask for its output.
10. **Is the block of a protected resource removed?** `prevent_destroy` sits inside the block, so it goes
    when the block goes.
11. **Does the change widen access?** Look for wildcard actions or resources, a trust policy with no
    condition, a broad right to pass a role, and anything newly reachable from outside.
12. **Does a secret land where others can read it?** Check state, plan output, logs, image layers and build
    arguments. Deleting a file in a later image layer does not remove it from the earlier one.
13. **Can an outsider's text or code run in the pipeline?** Look for a title or branch name placed in a shell
    line, for `pull_request_target` running the request's code or cache, and for an AI step with secrets.
14. **Do pipeline jobs hold more than they need?** Check the token's default rights, long-lived cloud keys,
    and outside actions named by a movable tag instead of a full commit.
15. **Does it remove a safety net or add an open-ended cost?** Look at backups, retention, alarms, deletion
    protection, and scaling or logging with no upper limit.

## Evidence

- A release finding names **the step, the line of code or workflow that contradicts it, and the state the
  system is left in**. A step that is missing names the point where it is needed.
- A rollback finding says what keeps happening, or what is lost, after the last rollback step.
- A replacement finding quotes the old and new address or argument, and what the resource holds.
- An access finding names who gains it, and to what.

Example: "Rollback step 2 in the runbook sets `DIGEST_ENABLED=false`. `digest/schedule.ts:18` reads it only
when a digest is queued, and `digest/worker.ts:30` never does, so digests already queued are still sent."

## Do not flag

- A missing rollback step for a change that going back to the previous version fully undoes.
- A replacement of something that holds no data and that nothing refers to by address.
- A wildcard where the service accepts nothing narrower; say so if you relied on it.
- A setting absent from one environment when the code has a safe default for it.
- Wider hardening of files that the change only passes through.

## Could not verify

- **The plan output, when a finding depends on it.** Name the resource and the action to look for.
- Which migrations are already applied, and what is waiting in a queue, in each environment. Give the
  read-only command or screen that would show it.
- Settings and secrets kept outside the repository. List each name and environment for the user to check.
- Branch protection, default token rights and other options set on the hosting service.
