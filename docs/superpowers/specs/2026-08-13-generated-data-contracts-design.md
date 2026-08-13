# Generated Data Contracts

## Goal

Make JSON Schema the executable source of truth for content operations, targets,
conditions, catalog routing, and runtime root types. Prevent schema and GDScript
contracts from drifting apart.

## Generation

`generate_data_contracts.mjs` reads `common.schema.json` and the shared catalog
manifest, then emits `scripts/generated/data_contracts.gd`. Generated output includes
effect/target/condition constants, catalog-to-schema routing, and typed accessors that
record JSON paths on type failures.

The validator and generator import the same 23-catalog manifest. CI runs generator
check mode and fails if committed output is stale.

## Runtime diagnostics

`DataStore` declares the expected root type at every load. Missing files, JSON parse
errors (including line number/message), and root type mismatches produce structured
diagnostics and safe empty fallbacks. Valid production catalogs must load with no
diagnostics.

## Verification

- AJV validation of all catalogs and schema self-tests.
- Generated-file freshness check.
- GDScript contract check for enums, catalog count, JSON-path diagnostics, valid
  production loading, and typed string access.
- Full data-reference, simulation, and release regression.
