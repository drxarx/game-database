\set ON_ERROR_STOP on

BEGIN;
SET LOCAL search_path = catalog, pg_catalog;
\ir seed_fixture.sql
\ir seed_documented.sql
COMMIT;
