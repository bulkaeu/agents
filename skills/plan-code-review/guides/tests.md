# Tests guide

Whether the tests would catch it if this change were wrong or were broken later. Whether the code is right
today belongs to the other reviewers; a bug you meet on the way is still worth reporting.

## Questions

1. **Which new or changed behaviour has no test?** List the behaviours first, from the code, and then name
   the test for each. Going from the tests to the code shows only what somebody already thought of.
2. **Would each test fail if the code were wrong?** Imagine the changed line removed or its condition
   inverted, and find the assertion that notices.
3. **Does a test only check its own set-up?** Look for an assertion on the value a mock was told to return,
   and an expected value worked out by the same code or formula it is testing.
4. **Can an assertion be skipped in silence?** Look for one inside a callback or loop that may never run, a
   missing `await`, and an expected error with no failure when nothing is raised.
5. **Are the values on each side of every limit tested?** For "at most 10", that is 10 and 11. A test at 5
   passes with the comparison written either way.
6. **Does a test depend on today's date?** Look for the real clock, a fixed date that will pass, the month's
   last day, and the time zone of the machine that runs it.
7. **Is the failure path tested?** Refused input, a call that errors and a step that stops half-way matter
   most, and they are the ones usually left out.
8. **Was an existing test deleted, loosened or rewritten to agree with the new code?** Say what it guarded,
   and whether the change was meant to alter that behaviour.
9. **Does the new test really run?** Check its name and folder against the runner's pattern, any skip or
   focus marker, and any condition on a setting that the automated run does not have.
10. **Could the test data exist in real use?** A mock with a method or shape the real thing lacks, or a
    record with only the easy fields, proves little.
11. **Is the risky part mocked away?** A query, constraint, transaction or permission check replaced by a
    fake is untested, however many tests call the code around it.
12. **Do tests depend on each other?** Look for shared records, order, random values with no fixed seed, and
    a global that is changed and not put back.

## Evidence

- **A missing test names the regression it would let through**: the edit somebody could make, and what a
  user would then see, with every test still passing.
- It also names the search that found no test, so that a reader can judge whether it looked in the right
  place.
- A test that proves nothing is shown by quoting its assertion and one wrong version of the code that it
  accepts.
- A finding about dates gives a date on which the test fails or stops testing anything.

Example: "`shipping/fee.ts:19` makes delivery free from 50. The only test, `fee.test.ts:8`, uses 80. If `>=`
became `>`, a customer paying exactly 50 would be charged for delivery and every test would still pass."

## Do not flag

- Code with nothing to get wrong: a plain pass-through, a constant, generated code.
- Behaviour already covered by a test at another level; name that test.
- A coverage percentage, or a missing test with no regression you can name.
- A mock of something outside the project, such as a payment provider, that keeps the real shape.
- Missing tests for a kind of code the repository never tests, unless a mistake there would be serious.

## Could not verify

- **Say that the tests were read and not run.** Name any whose result the finding depends on.
- Whether the automated run includes the new tests, when its configuration is outside the repository.
- Whether a mock matches an outside service whose real answers no file shows.
