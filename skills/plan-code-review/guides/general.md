# General guide

Whether the change does what it is meant to do, for every input and for everything that relies on it. A
step that fails is the `errors` reviewer's subject; this one asks what happens when everything worked and
later code meets the result.

## Questions

1. **Is a condition, an order or a limit wrong?** Look for an inverted test, a range that drops its first
   or last item, two steps in the wrong order, and a value used before it is set.
2. **What does each changed path do with input that is empty, missing, duplicated, very large, malformed
   or arriving twice at once?** Name the input and follow it to the wrong result.
3. **What does each small function return for odd values?** Try empty, zero, negative, too long and
   oddly formatted ones on every helper the change adds or edits. Short code gets the least attention.
4. **Who outside the diff relies on what changed?** Search for every caller of a changed signature, return
   value, file format or behaviour, including callers that use the name as text or through configuration.
5. **Did a shared package's signature change?** Its consumers may live in other repositories. Name each
   one you know of and could not check; a clean search of this checkout proves nothing about them.
6. **What later reads each new state, field or allowed action?** Follow it through unchanged code too:
   retries, submit, staff views, queued messages, exports, undo. A list of known states is often stale.
7. **Is moved code right, and not only moved?** Judge its logic as if it were new, then compare it with the
   old version: a move often changes a default, a scope or the order of two calls.
8. **Why was each removed guard or odd old line there?** Look in the history (`git log -S'<text>'`,
   `git blame <base> -- <file>`) before accepting the removal. Then say what covers that case now.
9. **Where does each value from outside end up?** Trace arguments, requests, files and environment
   variables to the path, command, query, markup or write they reach. Can one escape its intended place?
10. **Can a delete, overwrite, truncation or migration destroy data nobody meant to lose?** Check what the
    filter matches when its value is empty or missing.
11. **Does the change do what it claims?** Compare each claim in the pull-request text, ticket or commit
    messages with the code: a part never built, a part done differently, an effect nobody mentioned.
12. **Does it break a written rule?** Read `AGENTS.md`, `CLAUDE.md` and any contributing guide in the
    checkout and in each parent directory up to the home directory.
13. **Have you put every question to every changed file?** Do not stop at the first finding: a serious one
    draws attention away from the rest of the change.

## Evidence

- A finding about later code quotes both places: where the new state or value is made, and the line that
  reads it wrongly.
- A finding about callers names the search, and quotes the caller that breaks.
- A finding about a removed guard names the commit that added it, or says the history gives no reason.
- A broken written rule quotes the rule with its file, and the line that breaks it.
- A gap between claim and code quotes the claim.

Example: "`orders/status.ts:14` adds the state `paused`. `orders/reminders.ts:52`, which the change does not
touch, reminds every order that is not `closed`, so a customer with a paused order still gets reminders."

## Do not flag

- A new state that a later reader handles correctly through its default branch.
- A changed signature whose callers are all updated in the same change.
- A removed guard whose case can no longer happen, once you have found what now prevents it.
- An input that a caller or validator in the repository already rejects, unless another route skips it.
- A claim that differs from the code only in wording.

## Could not verify

- Consumers of a shared package or public format that are not in this checkout, by name where known.
- The claim check, when you could reach no pull-request text, ticket or commit message.
- The reason for a removed line, when the history is shallow or missing.
- Behaviour that depends on live data or on an outside service, with the assumption you made about it.
