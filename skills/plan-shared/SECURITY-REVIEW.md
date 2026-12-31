# Security review

Whether a change lets someone do what they should not be able to do. The answer is rarely in the diff
alone: the check that stops an attack often sits in middleware or a base class the change never
touched, and so does the proof that nothing stops it.

## When it runs

On a change that touches any of these:

- sign-in, sessions or tokens;
- permission, role or ownership checks;
- payments or money;
- personal data;
- file paths or uploads;
- shell commands;
- queries built from input;
- migrations or data deletion;
- a new endpoint, job, webhook or outside call;
- dependency manifests;
- secrets or security settings.

The controller judges this from the diff and the file list. **When unsure, it runs the reviewer.** The
report says which item applied, or why none did.

| Reader | Use |
| --- | --- |
| The controller of a pull-request review | This section, to decide whether to dispatch the security reviewer |
| The security reviewer | *Method*, *Where a value comes from*, *Questions*, *Evidence*, *Severity*, *Do not flag* and *Could not verify* |
| Whoever fixes a finding | *Fixing* |

## Method

In this order:

1. **Find how the repository already protects this kind of code**, middleware, base classes and shared
   dependencies included. Without it, a protected route looks open.
2. **List every entry point the change adds or alters.** For each one, name who may call it and quote
   where that is enforced.
3. **Trace each value that arrives from outside** to the path, command, query, markup or write it
   reaches.
4. **Examine every check the change removes or loosens**: what it guarded, and what guards it now.
5. **Look for secrets and personal data** written to logs, errors or responses.

## Where a value comes from

| Origin | Values |
| --- | --- |
| attacker-controlled | Request bodies, queries and headers; uploads; text another user stored; webhook bodies; model output |
| server-controlled | Settings and constants |

Trace the first kind. A value of the second kind is not a route in by itself.

## Questions

Ask question 1 of every entry point the change adds or alters, and each other question wherever the
change gives it something to ask about.

1. **Can user A read, change or delete user B's data?** Quote the line that ties the record to the
   caller. Then try the ways round it: a bulk action, a record reached through its parent, an export.
2. **Where do the caller's identity, tenant and address come from?** A header such as `X-Forwarded-For`
   or `X-User-Id` proves nothing unless a trusted proxy sets it and drops the caller's own.
3. **Can a caller set or see a field they should not?** Compare what the code accepts and returns with
   what this caller needs. Copying a whole body into a record, or returning a whole record, hides extras.
4. **Can input choose the host of a request the server makes?** If so, find what keeps it away from
   internal services, both on the first address and on any address it is redirected to.
5. **Is a webhook's signature checked on the raw body before anything acts on it?** Ask what an old or
   repeated delivery does.
6. **Which wrong tokens would the token check accept?** Try one that has expired, one issued for another
   service or purpose, and one that names its own signing method or key.
7. **Does access end when it should?** After a logout, a role change or a disabled account, look for a
   session, token or cached permission that still works.
8. **When a check meets an error, a timeout or a missing setting, is the result one that denies?**
9. **Can untrusted text reach an AI model that has tools or private data?** If so, find the limit in
   code. An instruction in the prompt is not a check.

## Evidence

A finding names all three:

- **the attacker** — who they are and what access they start with;
- **the route in**;
- **the result** — what they read, change or run.

It gives `file:line` for the entry point **and** for the missing or broken check.

**When a protection is found elsewhere, quote it, and then there is no finding.**

Example: "Any signed-in customer can read another customer's invoice. `invoices/routes.ts:31` takes
the invoice id from the URL, and `invoices/store.ts:18` loads it by id alone, with no check that the
invoice belongs to the caller."

## Severity

- **Critical** — an outsider or another customer's user can read or change data, or run code.
- **High** — a signed-in user can act beyond their role.
- **Medium** — a weakened check with another still behind it, a secret or personal data in a log, or paid
  or unbounded work that a low-privilege caller can trigger.
- **Low** — hardening the project already applies to sibling code.

## Do not flag

- **Denial of service and rate limits**, unless the change removes a limit, or lets a low-privilege
  caller trigger paid or unbounded work. Show the route to that work.
- **A weakness with no route in.**
- **Code the change did not touch.** A serious weakness there goes under `Reported only`.
- **Hardening the project applies nowhere.**
- **Test-only code.**
- **Anything that needs a scanner's database to judge**, such as a dependency's known vulnerabilities.

**An exposure in the changed code that you do not raise as a finding becomes a question for the user.**
Write it under `Reported only`, starting `Question:`, and say who could see or do what. Never leave it as
a plain statement, which asks nobody to decide.

Example: "Question: `teams/export.ts:22` gives every team member the billing address. Is that intended?"

## Could not verify

- **List every claim that needed a file or system you could not read**, under `Could not verify` in the
  reply. A guess written as a finding, or left out, hides the gap from the reader.
- **"Nothing found" names the entry points that were examined**, so a reader can see what the answer
  covers.

## Fixing

- **Never rule a security finding wrong without quoting the check that stops the attack.**
- **Add the check where sibling code has it**, so the next reader finds it where they look.
- **Add a test where sibling checks have tests.**
