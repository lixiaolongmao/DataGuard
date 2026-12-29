# Roadmap

This roadmap separates features present in the current v0.1.0 implementation from possible follow-up work. Planned items are not current capabilities.

## v0.1.0 — MVP (implemented)

- [x] Parse JSON arrays, single JSON objects, and line-delimited JSON records
- [x] Required-field and primitive-type validation
- [x] Numeric minimum / maximum constraints
- [x] String minimum / maximum length constraints
- [x] Enum validation
- [x] Duplicate-key detection with `unique_by`
- [x] JSON and Markdown report rendering
- [x] CLI report output to stdout or a file with `--output`
- [x] Help and version options
- [x] Unit tests and sample data

## v0.2.0 — Better diagnostics and integration (planned)

- [ ] More precise JSONL parse diagnostics, including source line context
- [ ] Nested field paths (for example, `profile.email`)
- [ ] Configurable handling of explicit `null` values
- [ ] A documented process exit-code contract for CI pipelines
- [ ] More test coverage for malformed input and boundary cases

## v0.3.0 — Input scale and extensibility (planned)

- [ ] Streaming JSONL validation to reduce peak memory use
- [ ] CSV input support
- [ ] Regex / pattern constraints
- [ ] Custom rule extension interface
- [ ] Benchmarks for larger datasets

## Scope notes

The current CLI reads complete input files into memory. JSONL parsing is line-oriented, and each non-empty line must contain one complete JSON value. The current CLI does not yet promise CI-friendly exit codes.
