# Architecture

DataGuard v0.1.0 has two layers:

1. **Core package (`dataguard`)** — parses JSON text, validates records against declarative rules, detects duplicate keys, and renders reports. The core does not perform filesystem IO, which keeps it deterministic and straightforward to test.
2. **CLI (`cmd/main`)** — reads arguments and files, calls the core, and prints JSON or Markdown output. Filesystem access is isolated behind MoonBit's async filesystem package.

## Validation flow

```text
JSON / JSONL text
       |
       v
 parse_records() ------> Array[Json]
                              |
Schema JSON -----------------+
                              v
                         validate()
                              |
                              v
                           Report
                         /        \
                    JSON output  Markdown output
```

## Rule evaluation

Each record is checked against `fields`. Each field rule is optional except `required`; configured constraints are evaluated independently so one value can produce multiple actionable issues. Duplicate detection is applied after field validation using the JSON string representation of the configured `unique_by` value.

## Error model

Every issue contains a 1-based record row, a field path, a stable machine-readable code, and a human-readable message. The report keeps aggregate counts and all issue details.
