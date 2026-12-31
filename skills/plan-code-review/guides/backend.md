# Backend guide

Whether server code stays correct when callers retry, requests overlap and several copies run at once.
Read it beside `general`. Who may call a route is the security reviewer's question, and the state left by
a failed step is the `errors` reviewer's.

## Questions

1. **Which callers written for the old contract stop working?** Compare the two shapes: inputs that became
   mandatory, output that is gone, renamed or formatted differently, and defaults that moved. A response
   value outside the fixed list a client matches against breaks it too.
2. **What does a repeat of the same call do after a timeout?** The first one may have succeeded with only
   its answer lost. Look at payments, sends, creations and counters.
3. **Is an idempotency key saved together with the effect?** Saved before or after, a crash between the two
   loses or repeats it. It also belongs to one caller, and reuse with different input must be refused.
4. **How long can a remote call hang, and how many layers repeat it?** Look for a missing timeout.
   Retries at several layers multiply, so a slow service receives far more calls just when it can least
   take them.
5. **Is a message or email sent before the data is committed?** A rollback then leaves a message about
   something that never happened. Sent after commit, what recovers it if the process dies in between?
6. **Can a consumer take the same message twice, or two messages in the wrong order?** Most queues and
   webhooks deliver at least once. An older update arriving late must not overwrite a newer one.
7. **When part of a batch of messages fails, which are acknowledged, retried or lost?** Check whether one
   message that always fails blocks those behind it or makes good ones run again.
8. **What stops a second request from acting on a value the first is about to change?** A read followed by
   a write needs a constraint, a lock or a conditional update. A transaction at the default isolation is
   rarely enough.
9. **Is each new list paged, with a maximum size and a stable order?** Sorting on a column with equal
   values skips or repeats rows between pages unless a unique column breaks the tie.
10. **Is money exact?** Look for floating point, a missing currency, rounding at more than one step, and
    split parts that do not add up to the total.
11. **In whose time zone is "today", "month end" or a deadline worked out?** The server's zone is rarely
    the user's. Then try the day the clocks change, when a local hour is missing or happens twice.
12. **Is state in process memory still right with several instances and after a restart?** Look at counters,
    locks, caches, timers and "already done" flags.
13. **Is a cache cleared on every path that writes the data, and does its key hold everything that changes
    the result?** Look for bulk writes, jobs and scripts, and for the user, tenant and language in the key.

## Evidence

- A race or a repeat is shown as a numbered order of events: who does what, and the wrong result.
- A contract finding quotes the old and the new shape, and names a client that reads it or says that the
  clients are outside the checkout.
- A money or time finding gives a worked value: the input, what the code computes, what is right.
- A cache finding quotes the write that leaves the old entry in place.

Example: "`credits/redeem.ts:27` reads the balance and `:33` writes the new one. Two requests both read 10,
both spend 10 and both write 0, so the customer spends 20. No constraint or lock covers the row."

## Do not flag

- A repeat that is harmless because the write sets the same value again.
- A race that a constraint already stops, when the code handles the constraint's error.
- A missing timeout where the shared client sets one; quote its setting.
- An unpaged list whose size the code itself fixes.
- In-memory state that only saves work and may safely be lost or differ between instances.

## Could not verify

- How many instances run, and what the queue promises about order and repeats, when no file says so. State
  the assumption the finding rests on.
- Clients in other repositories that read a changed response.
- A timeout or retry set outside the repository, in a proxy, gateway or queue.
