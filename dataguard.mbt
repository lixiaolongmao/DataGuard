///| DataGuard core data quality engine.
///| The core is deliberately pure: file IO and CLI concerns live in cmd/main.

#derive(ToJson)
pub struct Issue {
  row : Int
  field : String
  code : String
  message : String
}

pub suberror SchemaError {
  InvalidSchema(String, String, String)
}

pub struct Report {
  total : Int
  valid : Int
  invalid : Int
  duplicate : Int
  issues : Array[Issue]
}

pub fn Report::to_json(self : Report) -> Json {
  let issue_values : Array[Json] = self.issues.map(issue => {
    "row": issue.row,
    "field": issue.field,
    "code": issue.code,
    "message": issue.message,
  })
  {
    "total": self.total,
    "valid": self.valid,
    "invalid": self.invalid,
    "duplicate": self.duplicate,
    "pass_rate": if self.total == 0 { 100.0 } else { self.valid.to_double() * 100.0 / self.total.to_double() },
    "issues": issue_values,
  }
}

fn is_space(ch : UInt16) -> Bool {
  match ch {
    ' ' | '\t' | '\r' | '\n' => true
    _ => false
  }
}

fn trim_text(source : String) -> String {
  let mut start = 0
  let mut end = source.length()
  while start < end && is_space(source[start]) { start += 1 }
  while end > start && is_space(source[end - 1]) { end -= 1 }
  source[start:end].to_owned()
}

fn strip_utf8_bom(source : String) -> String {
  if source.length() > 0 && source[0] == 0xFEFF {
    source[1:].to_owned()
  } else {
    source
  }
}

fn string_code_point_length(source : String) -> Int {
  let mut count = 0
  let mut index = 0
  while index < source.length() {
    let current = source[index]
    if current >= 0xD800 && current <= 0xDBFF && index + 1 < source.length() {
      let next = source[index + 1]
      if next >= 0xDC00 && next <= 0xDFFF {
        index += 1
      }
    }
    count += 1
    index += 1
  }
  count
}

fn has_prefix(source : String, prefix : String) -> Bool {
  if prefix.length() > source.length() { return false }
  for i = 0; i < prefix.length(); i = i + 1 {
    if source[i] != prefix[i] { return false }
  }
  true
}

fn has_newline(source : String) -> Bool {
  for ch in source {
    if ch == '\n' { return true }
  }
  false
}

fn split_lines(source : String) -> Array[String] {
  let lines : Array[String] = []
  let mut start = 0
  for i = 0; i < source.length(); i = i + 1 {
    if source[i] == '\n' {
      lines.push(source[start:i].to_owned())
      start = i + 1
    }
  }
  if start <= source.length() {
    lines.push(source[start:].to_owned())
  }
  lines
}

fn object_get(value : Json, key : String) -> Json? {
  match value {
    Object(fields) => fields.get(key)
    _ => None
  }
}

fn string_value(value : Json?) -> String? {
  match value {
    Some(String(s)) => Some(s)
    _ => None
  }
}

fn bool_value(value : Json?) -> Bool {
  match value {
    Some(True) => true
    _ => false
  }
}

fn number_value(value : Json?) -> Double? {
  match value {
    Some(Number(n, ..)) => Some(n)
    _ => None
  }
}

fn value_type(value : Json) -> String {
  match value {
    Null => "null"
    True | False => "boolean"
    Number(_, ..) => "number"
    String(_) => "string"
    Array(_) => "array"
    Object(_) => "object"
  }
}

fn add_issue(issues : Array[Issue], row : Int, field : String, code : String, message : String) -> Unit {
  issues.push({ row, field, code, message })
}

fn[T] schema_error(path : String, code : String, message : String) -> T raise SchemaError {
  raise SchemaError::InvalidSchema(path, code, message)
}

fn allowed_key(key : String, allowed : Array[String]) -> Bool {
  allowed.contains(key)
}

fn validate_schema(schema : Json) -> Unit raise SchemaError {
  let top_fields = match schema {
    Object(fields) => fields
    _ => schema_error("$", "schema_type", "Schema root must be a JSON object.")
  }
  for (key, _) in top_fields {
    if !allowed_key(key, ["fields", "unique_by"]) {
      schema_error("$." + key, "unknown_schema_property", "Unknown schema property.")
    }
  }
  let fields = match top_fields.get("fields") {
    Some(Object(fields)) => fields
    Some(_) => schema_error("$.fields", "fields_type", "'fields' must be a JSON object.")
    None => schema_error("$.fields", "fields_required", "Schema must contain a 'fields' object.")
  }
  for (field, rule) in fields {
    let path = "$.fields." + field
    let rule_fields = match rule {
      Object(rule_fields) => rule_fields
      _ => schema_error(path, "field_rule_type", "Field rule must be a JSON object.")
    }
    for (key, _) in rule_fields {
      if !allowed_key(key, ["type", "required", "min", "max", "min_length", "max_length", "enum"]) {
        schema_error(path + "." + key, "unknown_field_rule", "Unknown field rule property.")
      }
    }
    let field_type = match rule_fields.get("type") {
      Some(String(value)) => {
        if !allowed_key(value, ["string", "number", "integer", "boolean", "array", "object", "null"]) {
          schema_error(path + ".type", "type_unknown", "Unsupported field type.")
        }
        Some(value)
      }
      Some(_) => schema_error(path + ".type", "type_type", "'type' must be a string.")
      None => None
    }
    match rule_fields.get("required") {
      Some(True) | Some(False) => ()
      Some(_) => schema_error(path + ".required", "required_type", "'required' must be a boolean.")
      None => ()
    }
    let minimum = match rule_fields.get("min") {
      Some(Number(value, ..)) => {
        if field_type != Some("number") && field_type != Some("integer") {
          schema_error(path + ".min", "numeric_rule_type", "'min' is only valid for number or integer fields.")
        }
        Some(value)
      }
      Some(_) => schema_error(path + ".min", "numeric_rule_type", "'min' must be a number.")
      None => None
    }
    let maximum = match rule_fields.get("max") {
      Some(Number(value, ..)) => {
        if field_type != Some("number") && field_type != Some("integer") {
          schema_error(path + ".max", "numeric_rule_type", "'max' is only valid for number or integer fields.")
        }
        Some(value)
      }
      Some(_) => schema_error(path + ".max", "numeric_rule_type", "'max' must be a number.")
      None => None
    }
    match (minimum, maximum) {
      (Some(minimum), Some(maximum)) => if minimum > maximum {
        schema_error(path, "numeric_range_conflict", "'min' must not be greater than 'max'.")
      }
      _ => ()
    }
    let min_length = match rule_fields.get("min_length") {
      Some(Number(value, ..)) => {
        if field_type != Some("string") {
          schema_error(path + ".min_length", "length_rule_type", "Length rules are only valid for string fields.")
        }
        if value < 0.0 || value != value.floor() {
          schema_error(path + ".min_length", "length_rule_value", "'min_length' must be a non-negative integer.")
        }
        Some(value)
      }
      Some(_) => schema_error(path + ".min_length", "length_rule_value", "'min_length' must be a non-negative integer.")
      None => None
    }
    let max_length = match rule_fields.get("max_length") {
      Some(Number(value, ..)) => {
        if field_type != Some("string") {
          schema_error(path + ".max_length", "length_rule_type", "Length rules are only valid for string fields.")
        }
        if value < 0.0 || value != value.floor() {
          schema_error(path + ".max_length", "length_rule_value", "'max_length' must be a non-negative integer.")
        }
        Some(value)
      }
      Some(_) => schema_error(path + ".max_length", "length_rule_value", "'max_length' must be a non-negative integer.")
      None => None
    }
    match (min_length, max_length) {
      (Some(minimum), Some(maximum)) => if minimum > maximum {
        schema_error(path, "length_range_conflict", "'min_length' must not be greater than 'max_length'.")
      }
      _ => ()
    }
    match rule_fields.get("enum") {
      Some(Array(_)) | None => ()
      Some(_) => schema_error(path + ".enum", "enum_type", "'enum' must be an array.")
    }
  }
  match top_fields.get("unique_by") {
    Some(String(field)) => {
      if field == "" {
        schema_error("$.unique_by", "unique_by_empty", "'unique_by' must not be empty.")
      }
      match fields.get(field) {
        Some(_) => ()
        None => schema_error("$.unique_by", "unique_by_unknown_field", "'unique_by' must reference a declared field.")
      }
    }
    Some(_) => schema_error("$.unique_by", "unique_by_type", "'unique_by' must be a string.")
    None => ()
  }
}

fn validate_record(record : Json, schema : Json, row : Int, issues : Array[Issue]) -> Bool {
  let before = issues.length()
  match record {
    Object(_) => ()
    _ => add_issue(issues, row, "$", "record_type", "Each record must be a JSON object.")
  }
  match object_get(schema, "fields") {
    Some(Object(fields)) => {
      for (field, rule) in fields {
        let value = object_get(record, field)
        let required = bool_value(object_get(rule, "required"))
        match value {
          None => if required {
            add_issue(issues, row, field, "required", "Required field is missing.")
          }
          Some(actual) => {
            match string_value(object_get(rule, "type")) {
              Some(expected) => {
                let actual_type = value_type(actual)
                let type_ok = if expected == "integer" {
                  match actual {
                    Number(n, ..) => n == n.floor()
                    _ => false
                  }
                } else {
                  actual_type == expected
                }
                if !type_ok {
                  add_issue(issues, row, field, "type", "Expected " + expected + ", got " + actual_type + ".")
                }
              }
              None => ()
            }
            match number_value(Some(actual)) {
              Some(n) => {
                match number_value(object_get(rule, "min")) {
                  Some(minimum) => if n < minimum {
                    add_issue(issues, row, field, "min", "Value is below the minimum.")
                  }
                  None => ()
                }
                match number_value(object_get(rule, "max")) {
                  Some(maximum) => if n > maximum {
                    add_issue(issues, row, field, "max", "Value exceeds the maximum.")
                  }
                  None => ()
                }
              }
              None => ()
            }
            match actual {
              String(text) => {
                let length = string_code_point_length(text).to_double()
                match number_value(object_get(rule, "min_length")) {
                  Some(minimum) => if length < minimum {
                    add_issue(issues, row, field, "min_length", "String is shorter than the minimum length.")
                  }
                  None => ()
                }
                match number_value(object_get(rule, "max_length")) {
                  Some(maximum) => if length > maximum {
                    add_issue(issues, row, field, "max_length", "String exceeds the maximum length.")
                  }
                  None => ()
                }
              }
              _ => ()
            }
            match object_get(rule, "enum") {
              Some(Array(choices)) => if !choices.contains(actual) {
                add_issue(issues, row, field, "enum", "Value is not in the allowed set.")
              }
              _ => ()
            }
          }
        }
      }
    }
    _ => ()
  }
  issues.length() == before
}

///| Validate records against a strictly validated schema.
///| Schema format: {"fields":{"name":{"type":"string","required":true}},"unique_by":"id"}
fn validate_rows(records : Array[(Json, Int)], schema : Json) -> Report raise SchemaError {
  validate_schema(schema)
  let issues : Array[Issue] = []
  let seen : Array[String] = []
  let mut duplicate_rows = 0
  let mut valid_count = 0
  let unique_field = string_value(object_get(schema, "unique_by"))
  for entry in records {
    let record = entry.0
    let row = entry.1
    let row_valid = validate_record(record, schema, row, issues)
    let duplicate = match unique_field {
      Some(field) => match object_get(record, field) {
        Some(value) => {
          let key = value.stringify()
          if seen.contains(key) { true } else { seen.push(key); false }
        }
        None => false
      }
      None => false
    }
    if duplicate {
      match unique_field {
        Some(field) => add_issue(issues, row, field, "duplicate", "Duplicate value for unique field.")
        None => ()
      }
    }
    if row_valid && !duplicate { valid_count = valid_count + 1 }
    if duplicate { duplicate_rows = duplicate_rows + 1 }
  }
  let invalid_count = records.length() - valid_count
  { total: records.length(), valid: valid_count, invalid: invalid_count, duplicate: duplicate_rows, issues }
}

///| Validate records with their original one-based source line numbers.
pub fn validate_with_line_numbers(records : Array[(Json, Int)], schema : Json) -> Report raise SchemaError {
  validate_rows(records, schema)
}

///| Validate records against a strictly validated schema.
///| Schema format: {"fields":{"name":{"type":"string","required":true}},"unique_by":"id"}
pub fn validate(records : Array[Json], schema : Json) -> Report raise SchemaError {
  let rows : Array[(Json, Int)] = []
  for i, record in records {
    rows.push((record, i + 1))
  }
  validate_rows(rows, schema)
}

///| Parse one JSON document. A leading UTF-8 BOM is ignored.
pub fn parse_json(source : String) -> Json raise {
  @json.parse(strip_utf8_bom(source))
}

///| Parse JSON arrays, objects, or JSONL while retaining source line numbers.
pub fn parse_records_with_line_numbers(source : String) -> Array[(Json, Int)] raise {
  let normalized = strip_utf8_bom(source)
  let trimmed = trim_text(normalized)
  if trimmed == "" { return [] }
  if has_prefix(trimmed, "[") {
    match @json.parse(trimmed) {
      Array(items) => {
        let records : Array[(Json, Int)] = []
        for i, item in items {
          records.push((item, i + 1))
        }
        records
      }
      _ => fail("JSON input must be an array of objects.")
    }
  } else if has_newline(normalized) {
    let records : Array[(Json, Int)] = []
    for line_index, line in split_lines(normalized) {
      let item = trim_text(line)
      if item != "" {
        records.push((@json.parse(item), line_index + 1))
      }
    }
    records
  } else {
    [(@json.parse(trimmed), 1)]
  }
}

///| Parse JSON array or newline-delimited JSON records.
pub fn parse_records(source : String) -> Array[Json] raise {
  parse_records_with_line_numbers(source).map(entry => entry.0)
}

///| Render a concise Markdown report.
pub fn markdown_report(report : Report) -> String {
  let rate = if report.total == 0 { 100.0 } else { report.valid.to_double() * 100.0 / report.total.to_double() }
  let builder = StringBuilder()
  builder.write_string("# DataGuard quality report\n\n")
  builder.write_string("| Metric | Value |\n|---|---:|\n")
  builder.write_string("| Total records | " + report.total.to_string() + " |\n")
  builder.write_string("| Valid records | " + report.valid.to_string() + " |\n")
  builder.write_string("| Invalid records | " + report.invalid.to_string() + " |\n")
  builder.write_string("| Duplicate records | " + report.duplicate.to_string() + " |\n")
  builder.write_string("| Pass rate | " + rate.to_string() + "% |\n\n")
  builder.write_string("## Issues\n\n")
  if report.issues.is_empty() {
    builder.write_string("No issues found.\n")
  } else {
    builder.write_string("| Row | Field | Code | Message |\n|---:|---|---|---|\n")
    for issue in report.issues {
      builder.write_string("| " + issue.row.to_string() + " | `" + issue.field + "` | `" + issue.code + "` | " + issue.message + " |\n")
    }
  }
  builder.to_string()
}
