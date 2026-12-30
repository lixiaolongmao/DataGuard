///|
///| Assert that a schema is rejected with the expected stable error code.
fn expect_schema_error(schema : Json, expected_code : String) -> Unit raise {
  let caught = try {
    let _ = @dataguard.validate([], schema)
    false
  } catch {
    @dataguard.SchemaError::InvalidSchema(_, code, _) => code == expected_code
  }
  assert_true(caught)
}

///|
test "valid schema keeps existing validation behavior" {
  let schema : Json = {
    "fields": {
      "id": { "type": "string", "required": true },
      "age": { "type": "integer", "min": 0, "max": 120 },
    },
    "unique_by": "id",
  }
  let records : Array[Json] = [
    { "id": "u1", "age": 20 },
    { "id": "u2", "age": 35 },
  ]
  let report = @dataguard.validate(records, schema)
  assert_eq(report.total, 2)
  assert_eq(report.valid, 2)
  assert_eq(report.issues.length(), 0)
}

///|
test "missing field and invalid range are reported" {
  let schema : Json = {
    "fields": {
      "name": { "type": "string", "required": true },
      "age": { "type": "number", "min": 0 },
    },
  }
  let report = @dataguard.validate([{ "age": -2 }], schema)
  assert_eq(report.total, 1)
  assert_eq(report.valid, 0)
  assert_true(report.issues.length() >= 2)
}

///|
test "duplicate unique key is reported" {
  let schema : Json = {
    "fields": { "id": { "type": "string", "required": true } },
    "unique_by": "id",
  }
  let report = @dataguard.validate([{ "id": "same" }, { "id": "same" }], schema)
  assert_eq(report.duplicate, 1)
  assert_eq(report.valid, 1)
}

///|
test "parse JSONL" {
  let records = @dataguard.parse_records("{\"id\":1}\n{\"id\":2}\n")
  assert_eq(records.length(), 2)
}

///|
test "schema root must be an object" {
  expect_schema_error([], "schema_type")
  expect_schema_error("schema", "schema_type")
}

///|
test "fields must exist and be an object" {
  expect_schema_error({}, "fields_required")
  expect_schema_error({ "fields": [] }, "fields_type")
  expect_schema_error({ "fields": null }, "fields_type")
}

///|
test "field rules must be objects" {
  expect_schema_error({ "fields": { "age": "integer" } }, "field_rule_type")
}

///|
test "unknown schema and field rule properties are rejected" {
  expect_schema_error({ "fields": {}, "extra": true }, "unknown_schema_property")
  expect_schema_error({ "fields": { "age": { "type": "integer", "pattern": "x" } } }, "unknown_field_rule")
}

///|
test "field rule values are type checked" {
  expect_schema_error({ "fields": { "age": { "type": 1 } } }, "type_type")
  expect_schema_error({ "fields": { "age": { "type": "banana" } } }, "type_unknown")
  expect_schema_error({ "fields": { "age": { "required": "yes" } } }, "required_type")
  expect_schema_error({ "fields": { "age": { "enum": "active" } } }, "enum_type")
}

///|
test "numeric and length constraints are validated" {
  expect_schema_error({ "fields": { "age": { "type": "number", "min": "zero" } } }, "numeric_rule_type")
  expect_schema_error({ "fields": { "name": { "type": "string", "min": 0 } } }, "numeric_rule_type")
  expect_schema_error({ "fields": { "age": { "type": "number", "min": 5, "max": 2 } } }, "numeric_range_conflict")
  expect_schema_error({ "fields": { "name": { "type": "string", "min_length": -1 } } }, "length_rule_value")
  expect_schema_error({ "fields": { "name": { "type": "string", "max_length": 1.5 } } }, "length_rule_value")
  expect_schema_error({ "fields": { "age": { "type": "integer", "min_length": 1 } } }, "length_rule_type")
  expect_schema_error({ "fields": { "name": { "type": "string", "min_length": 5, "max_length": 2 } } }, "length_range_conflict")
}

///|
test "unique_by must reference a declared non-empty field name" {
  expect_schema_error({ "fields": {}, "unique_by": 1 }, "unique_by_type")
  expect_schema_error({ "fields": {}, "unique_by": "" }, "unique_by_empty")
  expect_schema_error({ "fields": {}, "unique_by": "missing" }, "unique_by_unknown_field")
}

///|
test "enum and type constraints are both enforced" {
  let schema : Json = {
    "fields": {
      "state": { "type": "string", "enum": ["active", "inactive"] },
    },
  }
  let report = @dataguard.validate([{ "state": "active" }, { "state": "other" }, { "state": 1 }], schema)
  assert_eq(report.valid, 1)
  assert_eq(report.invalid, 2)
}

///| JSONL issue rows retain physical source line numbers, including blank lines.
test "JSONL preserves original source line numbers" {
  let records = @dataguard.parse_records_with_line_numbers("{\"name\":\"ok\"}\n\n{\"name\":\"\"}\n")
  assert_eq(records.length(), 2)
  assert_eq(records[0].1, 1)
  assert_eq(records[1].1, 3)
  let schema : Json = {
    "fields": { "name": { "type": "string", "required": true, "min_length": 1 } },
  }
  let report = @dataguard.validate_with_line_numbers(records, schema)
  assert_eq(report.issues.length(), 1)
  assert_eq(report.issues[0].row, 3)
}

///| A leading UTF-8 BOM is accepted for JSON documents and JSONL input.
test "leading UTF-8 BOM is ignored" {
  let document = @dataguard.parse_json("﻿{\"name\":\"ok\"}")
  assert_true(document.stringify() == "{\"name\":\"ok\"}")
  let records = @dataguard.parse_records_with_line_numbers("﻿{\"name\":\"ok\"}\n{\"name\":\"next\"}")
  assert_eq(records.length(), 2)
  assert_eq(records[0].1, 1)
  assert_eq(records[1].1, 2)
}

///| String length constraints count Unicode code points, not UTF-16 code units.
test "string length counts supplementary Unicode characters once" {
  let schema : Json = {
    "fields": { "name": { "type": "string", "min_length": 1, "max_length": 1 } },
  }
  let report = @dataguard.validate([{ "name": "😀" }], schema)
  assert_eq(report.valid, 1)
  assert_eq(report.issues.length(), 0)
}

///| String length constraints accept both inclusive boundaries.
test "string length accepts minimum and maximum boundaries" {
  let schema : Json = { "fields": { "name": { "type": "string", "min_length": 2, "max_length": 3 } } }
  let report = @dataguard.validate([{ "name": "ab" }, { "name": "abc" }, { "name": "a" }, { "name": "abcd" }], schema)
  assert_eq(report.valid, 2)
  assert_eq(report.invalid, 2)
  assert_eq(report.issues.length(), 2)
  assert_eq(report.issues[0].code, "min_length")
  assert_eq(report.issues[1].code, "max_length")
}

///| Explicit null is distinct from a missing required field.
test "null type accepts explicit null and rejects missing values" {
  let schema : Json = { "fields": { "value": { "type": "null", "required": true } } }
  let report = @dataguard.validate([{ "value": null }, {}], schema)
  assert_eq(report.valid, 1)
  assert_eq(report.invalid, 1)
  assert_eq(report.issues.length(), 1)
  assert_eq(report.issues[0].code, "required")
}

///| An optional unique field does not make missing values duplicates.
test "optional unique_by field ignores records where the field is absent" {
  let schema : Json = { "fields": { "id": { "type": "string" } }, "unique_by": "id" }
  let report = @dataguard.validate([{}, {}, { "id": "x" }, { "id": "x" }], schema)
  assert_eq(report.total, 4)
  assert_eq(report.duplicate, 1)
  assert_eq(report.valid, 3)
}

///| Enum membership remains exact for null and primitive values.
test "enum supports null and mixed primitive values" {
  let schema : Json = { "fields": { "value": { "enum": [null, "ready", 7, true] } } }
  let report = @dataguard.validate([{ "value": null }, { "value": "ready" }, { "value": 7 }, { "value": true }, { "value": false }], schema)
  assert_eq(report.valid, 4)
  assert_eq(report.invalid, 1)
}

///| Empty input is a valid empty dataset and has a 100 percent pass rate.
test "empty records produce an empty successful report" {
  let schema : Json = { "fields": {} }
  let report = @dataguard.validate([], schema)
  assert_eq(report.total, 0)
  assert_eq(report.valid, 0)
  assert_eq(report.invalid, 0)
  assert_true(report.issues.is_empty())
}
