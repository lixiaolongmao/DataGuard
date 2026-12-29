# DataGuard

**A lightweight data quality validator written in MoonBit.**

DataGuard validates JSON and JSONL records against a JSON schema-like rule file. It is designed as a small, local-first developer tool with a reusable pure validation core.

## Features (v0.1.0)

- Parse a JSON array, a single JSON object, or JSON Lines (one JSON value per line).
- Validate required fields and primitive types (`string`, `number`, `integer`, `boolean`, `array`, `object`).
- Validate numeric `min` / `max` and string `min_length` / `max_length`.
- Validate allowed values with `enum`.
- Detect duplicate values using `unique_by`.
- Emit a structured JSON report or Markdown report.
- Pure core functions with unit tests; native CLI IO is isolated in `cmd/main`.

## Requirements

- Current MoonBit toolchain (native backend).
- A working native C toolchain supported by MoonBit on your platform (the CLI uses `moonbitlang/async`, which includes native C stubs). On Windows, install the C/C++ build tools supported by your MoonBit toolchain and ensure the compiler is available in `PATH`.
- Network access on first dependency resolution if `moonbitlang/async` is not cached.

## Build and test

```bash
moon check
moon test
moon build --target native
```

## Run

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown
```

The second command prints a Markdown report. Redirect stdout to save it:

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown > report.md
```

## Schema format

```json
{
  "fields": {
    "id": { "type": "string", "required": true, "min_length": 2 },
    "age": { "type": "integer", "min": 0, "max": 120 },
    "status": { "type": "string", "enum": ["active", "inactive"] }
  },
  "unique_by": "id"
}
```

Supported field rules:

| Rule | Meaning |
|---|---|
| `required` | Reject a missing field when `true` |
| `type` | `string`, `number`, `integer`, `boolean`, `array`, or `object` |
| `min`, `max` | Inclusive numeric bounds |
| `min_length`, `max_length` | String length bounds |
| `enum` | Allowed JSON values |
| `unique_by` | Record-level unique key field |

## Report semantics

`valid` counts records with no field issues and no duplicate-key issue. `invalid` is `total - valid`. `duplicate` counts duplicate records (not the first occurrence). `pass_rate` is `valid / total * 100`; an empty input has a 100% pass rate.

## Current limitations

- `pattern` / regular-expression validation is not included in v0.1.0.
- JSONL is line-oriented; pretty-printed multi-line JSON objects should be supplied as a JSON array document instead.
- The CLI accepts positional arguments: `check INPUT SCHEMA [json|markdown]`.
- The first version reads each input file into memory; streaming validation and CSV support are planned follow-ups.
- The CLI currently prints reports to stdout; use shell redirection to save a report.

## Development

See [docs/architecture.md](docs/architecture.md) and [docs/roadmap.md](docs/roadmap.md).

## License

Apache-2.0. See [LICENSE](LICENSE).
