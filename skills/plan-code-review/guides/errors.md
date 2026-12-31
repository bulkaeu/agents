# Errors guide

What happens when something fails: who finds out, and what state is left behind. When every step worked
and later code misreads the result, that is the `general` reviewer's subject.

## Questions

1. **Is an error swallowed?** For each catch, rescue or ignored return value, name who learns of the
   failure. A log line that nobody is told to read, followed by carrying on, counts as nobody.
2. **Is a failure turned into a value that looks real?** An empty list, zero, `false` or `null` returned on
   error reads as "there are none", and the caller then acts on it.
3. **Is a failure reported as success?** Check exit codes, response statuses, "sent" messages, and jobs or
   rows marked done before the work is known to have finished.
4. **Which errors would a broad catch hide?** List what the guarded lines can raise, programming mistakes
   included, and name the ones the handler was not written for.
5. **Does a fallback hide the failure?** Old data, a second provider or a built-in default may be right, but
   the caller or an operator must be able to tell that it was used.
6. **If step two of three fails, what state is left?** Name each thing already written, sent or charged,
   who repairs it, and whether running the whole thing again is safe.
7. **What if the data changes after a message or email is queued?** By the time it is handled, the record
   may be cancelled, edited or deleted. Does it send old facts, fail for ever, or check again first?
8. **Can the clean-up itself fail or be skipped?** An error raised while cleaning up can replace the first
   one. An early return can leave a lock, a temporary file or a "running" flag behind.
9. **Can an error be lost because nothing waits for it?** Look for a promise not awaited, a background task
   or thread nobody checks, and a shell pipeline whose status is only that of its last command.
10. **In a loop over many items, what does one bad item do?** It may stop the rest or be skipped in
    silence. Check that the final count or message tells the two apart.
11. **What happens when the retries run out?** The last error must reach the caller. Look too for retrying
    something that can never succeed, such as invalid input.
12. **Can the person who sees the error act on it?** The cause should survive being wrapped or translated,
    and the text should say what failed and for which record.

## Evidence

- A finding names the failing call, how it fails, the line that hides it, and what the caller, user or
  operator then believes.
- A broad catch names at least one realistic error that it hides, and the line that raises it.
- A half-done state lists the steps in order, with a quoted line for each that has already taken effect.

Example: "`exports/run.py:58` catches `Exception` and returns `[]`. When the storage call on line 51 is
refused, `:72` writes an empty file and marks the export `complete`, so the customer downloads nothing and
no one is told."

## Do not flag

- An error passed on unchanged to a caller that handles it.
- A deliberate best-effort step, such as a metric or a cache write, whose failure changes no result.
- A catch for one expected error that has a correct answer, such as "already exists" on a create.
- A broad catch at the outermost edge that records the error and reports failure.
- A failure the language or framework already turns into a visible error.

## Could not verify

- Whether anyone is alerted, when alerts are set up outside the repository. Say which log line or metric
  the alert would have to watch.
- The errors an outside service or a closed library can really give, with the ones you assumed.
- Whether a repair job or manual procedure exists for a half-done state, when no file mentions one.
