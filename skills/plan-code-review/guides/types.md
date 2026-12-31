# Types guide

Which values can really exist here: what a type, class, schema or interface allows, and what a function
that parses or computes a value takes in and gives back. Whether a changed signature breaks its callers is
the `general` reviewer's question.

## Questions

1. **What invalid state does the type allow?** Look for fields that only make sense together, a flag that
   can disagree with a date, and a status whose required details are optional. Which code can build one?
2. **What does each function do with the values it can really get?** Try them one by one, by reading or with
   a one-line command that writes nothing (such as `python3 -B -c '<expression>'`). *Evidence* lists them.
3. **Can it return something its type or name does not promise?** Look for "not a number", infinity, minus
   zero, an empty text, a partly filled object, and a branch that falls through and returns nothing.
4. **Does a wider type make a field public?** A response built by copying, extending or returning a whole
   record gains every field added to that record later, with no edit where the response is sent.
5. **Is a missing value passed where one is required?** Look for a cast, a "never null" mark, an untyped
   value or a filler default that quiets the type checker instead of handling the gap.
6. **Is outside data only labelled with a type?** A cast on parsed JSON, a row or an environment variable
   checks nothing at run time. The failure then appears far from where the value came in.
7. **Is a rule enforced in one way of building the value and not in the others?** Compare the constructor,
   the copy or update method, the loader from storage, and any field that can be changed afterwards.
8. **Does every place that branches on a type know its new member?** Search for switches, maps and lists of
   the old members, and look at what the default branch does with the new one.
9. **Can two values of the same loose type be swapped?** Two ids, an amount and a percentage, or seconds and
   milliseconds pass the checker in the wrong order. Report it when a call has it wrong or easily could.
10. **Do two definitions of the same thing disagree?** Compare the type with the database column, the
    validation schema and the API description: missing or not, length, and the allowed values.
11. **Does the value survive being saved and read back?** Dates, decimals, very large integers, sets and
    unknown fields often change in JSON or in a cache.

## Evidence

- **Say which values you tried on each function**, with the result of every one that went wrong. Pick from
  empty, only spaces, zero, negative, the limit and one past it, the largest, missing, the wrong letter
  case, another country's separators, a duplicate, and input that is only partly valid.
- When you ran a command, quote it and what it printed. Copy the function's logic into the line; do not
  import project code that does work when it loads.
- An invalid state names the code that can create it and the code that then goes wrong.
- A public field names the field, the type it came from and the response that now carries it.

Example: "`parse_duration` at `jobs/time.py:9` returns 0 for `1h30`, because its pattern needs a final unit.
`jobs/run.py:44` treats 0 as no limit, so the job never stops. Tried: `90s`, `1h`, `0s`, empty, `1h30`."

## Do not flag

- An invalid state that no code can build, where every way in is checked; quote the check.
- A loose type inside one short function, where every use is in view.
- A request for a stricter type with no wrong value that it would stop.
- A cast straight after a check that proves it.
- A type shape that a library, protocol or generated file requires.

## Could not verify

- The values an outside caller or stored data really holds. Say which ones you assumed can arrive.
- A function you could only read and not try, with the value whose result you are unsure of.
- Which consumers of a response would show or store a newly public field.
