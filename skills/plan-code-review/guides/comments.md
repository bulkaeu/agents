# Comments guide

Whether what the change says in words is true: comments, docstrings, documents, and descriptions of an API
or a file format. Code that is wrong while its comment is right belongs to the `general` reviewer; report
the mismatch once and say which side looks right.

## Questions

1. **Does the code contradict the text?** Check each statement about order, units, defaults, limits, errors
   raised and what is returned against the lines it describes.
2. **Did the change make unchanged text false?** Search the repository's documents and comments for the old
   name, value, path or behaviour. The diff does not show the ones that were missed.
3. **Does a contract still match?** Compare the API description, schema, docstring or typed stub with the
   real fields, statuses, required inputs and errors. Other people build against it without seeing the code.
4. **Will the text be wrong after a small change nearby?** Look for a copied number, a full list of cases or
   callers, a line number, and words such as "currently" or "the only place".
5. **Do the commands, paths, options and examples work as written?** Find each one in the repository. A
   reader copies them exactly.
6. **Does a promise hold on every path?** "Never null", "safe to run twice", "sorted" and "the caller must
   hold the lock" each need the code, and every caller, to keep them.
7. **Do two texts disagree?** The same fact in a guide, a setting's description and a comment drifts apart
   when only one of them is edited.
8. **Is a surprising line left without its reason?** Only when a careful reader would "fix" it and break
   something; name what they would break.
9. **Does the comment only repeat the code, or describe code that is gone?** Include notes to do something
   the change has just done, and old code left commented out.

## Evidence

- Quote the text **and** the line that makes it false, each with its `file:line`.
- Say who is misled and what they would then do wrong: call it with the wrong unit, skip a check, run a
  command that fails.
- For text that will become wrong, name the ordinary edit that would do it.

Example: "`docs/import.md:22` says rows with no email are skipped. `import/rows.py:40` now stops the whole
import at the first one, so an operator who follows the guide loads half a file."

## Do not flag

- Spelling, tone, length or grammar, unless the sentence means something else because of it.
- A missing comment on code that is clear without one.
- A document that describes the past on purpose: a changelog, a decision record, a dated note.
- An example that is simplified and says so.
- Text generated from the code, when the source it is generated from is right.

## Could not verify

- A statement about an outside service, a legal rule or a business decision that no file confirms.
- A command that would change something if you ran it. Say that you compared it with the script's options
  and did not run it.
- Documents kept outside the repository, such as a wiki or a published API page, that may repeat the text.
