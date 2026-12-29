# DataGuard

**A lightweight data quality validator written in MoonBit.**

DataGuard checks JSON and JSONL records against a small, declarative rule file. It is designed as a local-first developer tool with a reusable validation core and a command-line interface.

## Features

- Accept a JSON array, a single JSON object, or line-delimited JSON (one JSON value per line).
- Validate required fields and primitive types: `string`, `number`, `integer`, `boolean`, `array`, and `object`.
- Check numeric `min` / `max` and string `min_length` / `max_length`.
- Restrict values with `enum`.
- Detect duplicate values with the record-level `unique_by` rule.
- Generate JSON or Markdown reports, either on stdout or in a file.
- Keep the reusable validation logic separate from CLI file I/O.

## Requirements

- MoonBit toolchain.
- Native build tools supported by the MoonBit native backend.
- Network access may be needed on first dependency resolution.

## Build and test

Run these commands from the repository root:

```bash
moon check
moon test
moon build --target native
```

## Quick start

Validate the included JSONL example and print a JSON report:

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json
```

Print a Markdown report:

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown
```

Write a report to a file:

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown --output report.md
moon run cmd/main -- check examples/users.jsonl examples/schema.json json --output report.json
```

See all options:

```bash
moon run cmd/main -- --help
moon run cmd/main -- --version
```

The CLI usage is:

```text
moon run cmd/main -- check <data-file> <schema-file> [json|markdown] [--output <report-file>]
```

The report format defaults to `json`. The optional format argument can be `json` or `markdown`.

## Rule file

A schema is a JSON object with a `fields` object and optional record-level `unique_by` setting:

```json
{
  "fields": {
    "id": {
      "type": "string",
      "required": true,
      "min_length": 2
    },
    "age": {
      "type": "integer",
      "min": 0,
      "max": 120
    },
    "status": {
      "type": "string",
      "enum": ["active", "inactive"]
    }
  },
  "unique_by": "id"
}
```

| Rule | Meaning |
|---|---|
| `required` | Report a missing field when set to `true`. |
| `type` | Expected JSON type: `string`, `number`, `integer`, `boolean`, `array`, or `object`. |
| `min`, `max` | Inclusive numeric bounds. |
| `min_length`, `max_length` | String length bounds. |
| `enum` | Array of allowed JSON values. |
| `unique_by` | Field whose value must be unique across records. |

Rules are optional unless configured. Multiple applicable constraints can produce multiple issues for one field.

## Report fields

The JSON report contains `total`, `valid`, `invalid`, `duplicate`, `pass_rate`, and an `issues` array. Each issue includes a 1-based record row, field, machine-readable code, and message.

- `valid`: records with no field issues and no duplicate-key issue.
- `invalid`: total records minus valid records.
- `duplicate`: duplicate records after the first occurrence of a key; this is a subset of invalid records.
- `pass_rate`: valid / total × 100. An empty input is reported as 100%.

## Library API

The core exposes functions and types for embedding DataGuard in another MoonBit program:

- `parse_json(source)`
- `parse_records(source)`
- `validate(records, schema)`
- `Report::to_json()`
- `markdown_report(report)`

The core validation functions do not perform file I/O. The CLI handles reading input and writing reports.

## Current scope and limitations

- Regular-expression / `pattern` validation is not implemented in v0.1.0.
- JSONL is line-oriented: each non-empty line must contain one complete JSON value. Use a JSON array document for pretty-printed multi-line records.
- Input files are read into memory; streaming validation is not implemented.
- CSV input, nested field paths, configurable null handling, and custom rule extensions are not implemented.
- The CLI currently reports validation results but does not define a CI-oriented non-zero exit-code contract.

## Project documentation

- [Architecture](docs/architecture.md)
- [Roadmap](docs/roadmap.md)
- [Project proposal](docs/project-proposal.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md)

## License

Apache-2.0. See [LICENSE](LICENSE).
