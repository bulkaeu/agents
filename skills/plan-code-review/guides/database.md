# Database guide

Whether a migration, query or transaction is safe on a database that is full, busy and still used by the
version now running. The order of the wider release belongs to the `infra` reviewer, and a race between a
check and a write to the `general` reviewer, with `backend`.

## Questions

1. **Does a statement scan or rewrite an existing table while it holds a strong lock?** Look at plain index
   builds, type changes, a default computed for each row, and constraints checked at once.
2. **Is there a limit on waiting for a lock?** A schema change stuck behind one long query can make every
   later query on that table wait behind it, even when the change itself would be instant.
3. **Is a concurrent index built inside a transaction?** PostgreSQL refuses it, and tools add one silently.
   Alembic needs an autocommit block; MikroORM `isTransactional()` false **and** `allOrNothing: false`.
4. **What does a second run do after a failed one?** A failed concurrent build leaves an invalid index, and
   `IF NOT EXISTS` then skips over it. Without a transaction, earlier statements stay applied too.
5. **Does the code running today still work after this migration, and the new code before it?** Find the
   order the repository deploys in. Both versions usually run together for a while, whatever the order.
6. **Does anything still use a dropped or renamed column or table?** Search views, jobs, reports, raw
   queries and other services. An ORM may name every column it knows, even ones the code never reads.
7. **Is a drop and an add really a rename?** Generators often cannot tell. The new column starts empty and
   the old values are gone.
8. **Can existing rows break a new constraint?** Check required, unique, check and foreign key. Then ask if
   the running code still inserts rows that break it.
9. **Is a backfill split into batches, safe to restart and apart from the schema change?** Look too for the
   rows written while it runs, and for its filter: which rows does it wrongly include or leave out?
10. **After a rollback, which values are gone for good?** Recreating a dropped column brings back no
    values. When there is no way back, the change must say so; an inherited empty `down` does not.
11. **Does a generated migration do more or less than the model change?** Compare them line by line.
    Renames, defaults and check constraints are often missed. Is the tool's snapshot updated with it?
12. **Does each new foreign key, filter or sort have an index it can use?** Compare column order with the
    existing indexes. PostgreSQL does not index the referencing side of a foreign key by itself.
13. **When the database reports a serialization failure or deadlock, is the whole transaction retried?**
    Repeating only the last statement is not enough: the values read earlier are out of date.
14. **What slow work happens between begin and commit?** Look for calls to other services and for loops
    that grow with the data. Locks and the connection stay taken until the last of it ends.
15. **Does every new table and raw query keep tenants apart?** Compare the row policy, whether it also binds
    the table's owner, and the tenant filter with those of the neighbouring tables and queries.

## Evidence

A finding names three things:

- **the statement**, quoted. For a generated migration, quote what the tool will run, not only the model;
- **the state that makes it fail**: rows in the table, a query in progress, the version still deployed;
- **what then happens**: writes stop, the migration aborts half-way, values are lost.

The table's size is usually not in the repository, so **state the size the finding assumes** and what
suggests it. When the size decides the severity, say at which size it would drop.

Example: "`0042_add_region.sql:3` adds `region text NOT NULL` with no default to `shipments`. Any existing row
makes the statement fail, and the release stops. This assumes the table has rows; `seed/` and the shipment
list suggest that it does."

## Do not flag

- **An index or constraint on a table that the same change creates.** It is empty.
- A brief lock on a table that is plainly tiny, such as a fixed list of countries.
- A constant default on a new column where the database version stores it without rewriting the table.
- A missing `down` in a project that states it only moves forward.
- A missing index on a query that runs rarely over few rows.
- An old migration that has already been applied, unless the change edits it.

## Could not verify

- The table's size, how busy it is and whether existing rows break a constraint. Give the read-only query
  that would answer it, and leave the running to the user.
- The database version and settings, when the finding depends on them and no file names them.
- The query plan. Say which index you expect it to use, and why.
- Reports, exports and other services that read the table from outside the checkout.
