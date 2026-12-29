# Architecture

DataGuard v0.1.0 is organized around a reusable validation core and a thin command-line layer.

## Components

1. **Core package (`dataguard`)** — parses JSON text, validates records against declarative rules, detects duplicate keys, and renders reports. Validation and report construction do not perform filesystem I/O.
2. **CLI (`cmd/main`)** — parses command-line arguments, reads the input and rule files, calls the core API, and writes the selected report to stdout or a file. Filesystem operations use the MoonBit async filesystem package.

## Data flow

```text
Input file (JSON array / object / JSONL)       Rule file (JSON)
                  |                                  |
                  v                                  v
          parse_records()                         parse_json()
                  |                                  |
                  +------------------+---------------+
                                     v
                                  validate()
                                     |
                                     v
                                   Report
                                  /      \
                                 v        v
                           to_json()  markdown_report()
                                 \        /
                                  v      v
                          stdout or --output file
```

## Input parsing

- A document whose trimmed text begins with `[` is parsed as a JSON array.
- A document containing line breaks and not beginning with `[` is treated as JSONL; blank lines are ignored and each non-empty line is parsed as one JSON value.
- Otherwise, the input is parsed as one JSON value and wrapped as a single record.

For predictable JSONL behavior, each line must contain a complete JSON value. Pretty-printed multi-line objects belong in a JSON array document instead.

## Rule evaluation

The schema's `fields` object maps field names to optional constraints:

- `required` reports a missing field when true.
- `type` checks the JSON type. The special `integer` type accepts numeric values with no fractional part.
- `min` and `max` constrain numeric values.
- `min_length` and `max_length` constrain string lengths.
- `enum` checks whether the value is one of the configured JSON values.

Configured constraints are evaluated independently, so a value may produce more than one issue.

After field validation, `unique_by` checks a configured field across records. A repeated value marks the later record as a duplicate; the first occurrence is retained. Records with any field issue or duplicate issue are counted as invalid.

## Report model

Each issue contains:

- `row`: 1-based record index
- `field`: field name (or `$` for a record that is not a JSON object)
- `code`: machine-readable issue code
- `message`: human-readable explanation

The report aggregates total, valid, invalid, and duplicate record counts. Its pass rate is valid / total × 100; an empty input is treated as a 100% pass rate.

## Current boundaries

The current implementation reads complete files into memory. It does not yet provide streaming validation, CSV support, nested field paths, regular-expression constraints, configurable null handling, or a CI-oriented exit-code contract.
