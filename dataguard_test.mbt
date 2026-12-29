///|
test "valid record passes required and type rules" {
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
  let report = validate(records, schema)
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
  let report = validate([{ "age": -2 }], schema)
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
  let report = validate([{ "id": "same" }, { "id": "same" }], schema)
  assert_eq(report.duplicate, 1)
  assert_eq(report.valid, 1)
}

///|
test "parse JSONL" {
  let records = parse_records("{\"id\":1}\n{\"id\":2}\n")
  assert_eq(records.length(), 2)
}
