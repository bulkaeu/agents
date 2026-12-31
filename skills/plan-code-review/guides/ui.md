# UI guide

Whether a screen behaves correctly while data loads, fails or changes, and for people who use a keyboard
or another language. Read it beside `general`. Whether a component already exists is the project-fit
reviewer's question, and who may call a server action is the security reviewer's.

## Questions

1. **What does each new view show while loading, when empty, on an error and with part of the data?** An
   error shown as "nothing here" misleads. Check that the user can try again without losing their place.
2. **Can an old response overwrite a newer one?** Type quickly in a search box or switch records: the first
   request may finish last. Look for a cancel, or a check that the answer still matches the question.
3. **Do the server and the browser render the same first output?** Time, time zone, locale, random values,
   `window` and stored preferences differ, and the page can then keep wrong content or handlers.
4. **Is state copied from props and then left behind?** When the record changes but the component stays
   mounted, the copy keeps the old record's values, and a save writes them to the new one.
5. **Does an effect run something the user should trigger?** A purchase, a send or a tracking call inside
   an effect repeats on remount, reload or a changed dependency.
6. **Can a form be sent twice, and does it keep its input when sending fails?** A disabled button must also
   become usable again after an error.
7. **Does a form error reach the user?** Server errors belong with their field, with text linked to the
   field for a screen reader, and focus should move to the first one.
8. **Does each new control work by keyboard and have a name?** Look for a click handler on a plain element,
   an icon-only button with no label, and a drag with no other way to do the same thing.
9. **Where does focus go when a dialog or menu opens and closes?** It should move in, stay in while a modal
   dialog is open, leave on Escape and return to what opened it.
10. **Does the browser receive fields it does not show?** Passing a whole record from server to client code
    sends every field in it, private ones included, even when the screen prints only a name.
11. **Is every new text in every language file, with its plurals?** Look for sentences joined from pieces,
    and for dates, numbers and currency formatted by hand instead of by locale.
12. **Does an optimistic update undo itself when the request fails?** Check too that lists, counts and
    other open views of the same record are refreshed after a success.
13. **Does it work only in development?** In Next.js, `useSearchParams` with no `Suspense` boundary above it
    runs in development and fails the production build of a static page.

## Evidence

- A finding names the user's steps and what they then see, not only the missing code.
- A finding about an old response gives the order of the two requests and the state that ends up wrong.
- A finding about a private field quotes where the record crosses to the browser, and names the field.
- A finding about keyboard or focus quotes the element and says which key or reader gets nothing.

Example: "`people/Search.tsx:41` stores every answer it gets. Type `an`, then `anna`: if the answer for `an`
comes second, the box says `anna` and the list shows everyone matching `an`."

## Do not flag

- A missing loading or error state that a parent boundary, route file or shared wrapper supplies.
- An old answer that the data library already drops; name the library's behaviour you rely on.
- A native element for not repeating the role or key handling the browser gives it.
- Missing translations in a project with one language and no language files.
- Memoisation or fewer renders, with no slowness a user would notice.

## Could not verify

- **Always write that layout, overlap, narrow screens and contrast were not checked.** A diff does not show
  them; they need the page open in a browser.
- What a screen reader really says, when the finding rests on more than a missing name or link.
- The fields in a record whose type or query is outside the checkout.
