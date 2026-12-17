# MiRanking 1.124 — Revisión y aplicación

## Alcance

`MiRanking_1.124_public_reviews.sql` changes permissions, policies and RPC definitions only. It creates no tables, adds no columns and changes no user rows. It runs in one transaction and aborts when the inspected tables, policies, indexes, required functions or columns differ from the expected schema.

The public APIs return approved reviews, safe public-list projections, link-shared list projections, the Podium, and the global anime ranking. Anonymous callers do not receive review IDs, author IDs, list tokens, list owner IDs, or reaction identities. Authenticated callers keep direct owner access to their pending or rejected reviews and to their own lists. Reactions and block management use narrowly scoped RPCs.

## Isolated validation

The GitHub Actions workflow `MiRanking isolated PostgreSQL validation` starts a disposable PostgreSQL 16 service for each run. It uses no Supabase credentials, network database, repository secrets, fixtures from production, or persistent database. It runs, in order:

1. `tests/postgres-bootstrap.sql` — the reviewed schema and policy snapshot.
2. `MiRanking_1.124_public_reviews.sql` — the complete migration.
3. `tests/public-reviews-permissions.sql` — ACL, owner, RLS, column grant, and `search_path` assertions.
4. `tests/public-reviews-functional.sql` — disposable fixtures inside a transaction that ends with `ROLLBACK`.
5. `node --test tests/global-sections.test.cjs` — browser and Supabase mocks plus inline script syntax checks.

This validates the migration against the bootstrap snapshot in real PostgreSQL. It does not prove that every part of a Supabase project, PostgREST, Auth, or Cloudflare behaves identically.

## Application procedure

1. Confirm the target is a non-production database and that the SQL editor/session runs as `postgres` or an equivalent database owner able to create the five non-login roles and transfer the listed RPC owners.
2. Capture a schema-only backup and save the current definitions, owners, ACLs, policies and grants of all affected objects. Do not include user rows in a test fixture export.
3. Confirm `social_reviews_user_saga_unique`, `social_lists_token_key`, `social_blocks_pkey`, both reaction primary keys, RLS, and the required existing RPC signatures are present. The migration repeats these checks and aborts on drift.
4. Execute the whole `MiRanking_1.124_public_reviews.sql` file in one session. Do not split its transaction into statements or continue after an error.
5. Run `tests/public-reviews-permissions.sql` in the same isolated database. It is read-only inside a transaction and rolls back.
6. Run `tests/public-reviews-functional.sql` only in a disposable database. It inserts reserved fixtures and relies on its final `ROLLBACK`; it must never be run in production.
7. Smoke-test the frontend against that same isolated database. The Preview currently does not have a separate Supabase project, so it cannot demonstrate the new RPCs until it is connected to an isolated environment with this migration.

## Post-apply checks

- Confirm all five `miranking_*` capability roles are `NOLOGIN`, `NOINHERIT`, `NOBYPASSRLS`, have no role memberships, and no longer have `CREATE` on `public`.
- Confirm the ten reviewed RPCs have empty `search_path`, the intended non-login owner, no `PUBLIC EXECUTE`, and only the intended `anon` / `authenticated` execution grants.
- Confirm RLS remains enabled on all 12 social tables, anonymous table SELECT is denied, review reactions remain owner-readable only, and authenticated direct reaction writes are denied.
- Confirm the migration transaction committed and inspect the Supabase API schema cache before testing RPC calls.

## Reversal

If any statement fails before `COMMIT`, the migration transaction rolls back as a unit; stop and inspect the error rather than retrying against production.

After a successful commit, the migration contains no user-data writes to undo. A generic downgrade is intentionally not included: `miranking_get_shared_list(text)` and `miranking_global_public_lists(text, integer)` change their result shapes, so a safe reversal must restore the exact pre-apply function definitions, owners, ACLs, RLS policies, and grants captured in step 2. Restore only those schema objects and privileges; do not restore a database dump with table data and do not use a blanket `DROP ... CASCADE`. Review and test that object-level rollback in disposable PostgreSQL before using it on any shared environment.

## Production status

The migration has not been executed against Supabase production. No production data, RLS, grants, DNS, Cloudflare settings, or environment variables were changed by this validation work.
