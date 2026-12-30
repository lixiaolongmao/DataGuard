
///| DataGuard command line entry point.

fn print_help() -> Unit {
  println("DataGuard - JSON / JSONL data quality checker")
  println("")
  println("Usage:")
  println("  moon run cmd/main -- check <data-file> <schema-file> [format] [--output <report-file>]")
  println("")
  println("Commands:")
  println("  check                 Validate JSON or JSONL data")
  println("")
  println("Options:")
  println("  -h, --help            Show help information")
  println("  -V, --version         Show version information")
  println("  --output <file>       Write report to a file")
  println("")
  println("Formats:")
  println("  json                  JSON report (default)")
  println("  markdown              Markdown report")
  println("")
  println("Examples:")
  println("  moon run cmd/main -- check examples/users.jsonl examples/schema.json")
  println("  moon run cmd/main -- check examples/users.jsonl examples/schema.json json")
  println("  moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown")
  println("  moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown --output report.md")
}

///|
async fn main {
  let args = @env.args()

  if args.length() < 2 {
    print_help()
    return
  }

  if args[1] == "--help" || args[1] == "-h" {
    print_help()
    return
  }

  if args[1] == "--version" || args[1] == "-V" {
    println("DataGuard version 0.2.0")
    return
  }

  if args[1] != "check" {
    @stdio.stderr.text.write("Error: unknown command '" + args[1] + "'.\n")
    @stdio.stderr.text.write("Run 'moon run cmd/main -- --help' for usage.\n")
    @env.exit(2)
  }

  if args.length() >= 3 && (args[2] == "--help" || args[2] == "-h") {
    print_help()
    return
  }

  if args.length() < 4 {
    @stdio.stderr.text.write("Error: missing input file or schema file.\n")
    @stdio.stderr.text.write("Usage: moon run cmd/main -- check <data-file> <schema-file> [format] [--output <report-file>]\n")
    @env.exit(2)
  }

  let input_path = args[2]
  let schema_path = args[3]

  let mut format = "json"
  let mut output_path = ""

  let mut i = 4
  while i < args.length() {
    if args[i] == "json" || args[i] == "markdown" {
      format = args[i]
    } else if args[i] == "--output" {
      if i + 1 < args.length() {
        output_path = args[i + 1]
        i = i + 1
      } else {
        @stdio.stderr.text.write("Error: --output requires a file path.\n")
        @env.exit(2)
      }
    } else {
      @stdio.stderr.text.write("Error: unknown option or format '" + args[i] + "'.\n")
      @stdio.stderr.text.write("Supported formats: json, markdown\n")
      @stdio.stderr.text.write("Run 'moon run cmd/main -- --help' for usage.\n")
      @env.exit(2)
    }
    i = i + 1
  }

  let input = try {
    @fs.read_file(input_path).text()
  } catch {
    _ => {
      @stdio.stderr.text.write("Error: failed to read data file '" + input_path + "'.\n")
      @env.exit(3)
      panic()
    }
  }
  let schema_text = try {
    @fs.read_file(schema_path).text()
  } catch {
    _ => {
      @stdio.stderr.text.write("Error: failed to read schema file '" + schema_path + "'.\n")
      @env.exit(3)
      panic()
    }
  }

  let records = try {
    @app.parse_records_with_line_numbers(input)
  } catch {
    _ => {
      @stdio.stderr.text.write("Error: failed to parse data file '" + input_path + "'.\n")
      @env.exit(3)
      panic()
    }
  }
  let schema = try {
    @app.parse_json(schema_text)
  } catch {
    _ => {
      @stdio.stderr.text.write("Error: failed to parse schema JSON file '" + schema_path + "'.\n")
      @env.exit(3)
      panic()
    }
  }
  let report = try {
    @app.validate_with_line_numbers(records, schema)
  } catch {
    @app.SchemaError::InvalidSchema(path, code, message) => {
      @stdio.stderr.text.write("Error: invalid schema at " + path + " [" + code + "]: " + message + "\n")
      @env.exit(2)
      panic()
    }
  }

  let output = if format == "markdown" {
    @app.markdown_report(report)
  } else {
    report.to_json().stringify(indent=2)
  }

  if output_path != "" {
    try {
      @fs.write_file(output_path, output)
    } catch {
      _ => {
        @stdio.stderr.text.write("Error: failed to write report file '" + output_path + "'.\n")
        @env.exit(3)
        panic()
      }
    }
    println("Report written to: " + output_path)
  } else {
    println(output)
  }

  if report.invalid > 0 {
    @stdio.stderr.text.write("DataGuard: validation completed with " + report.invalid.to_string() + " invalid record(s).\n")
    @env.exit(1)
  }
}
