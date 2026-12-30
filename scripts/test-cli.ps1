param()
$ErrorActionPreference = "Stop"
# PowerShell 7 can promote native stderr to terminating errors when this
# preference is enabled. DataGuard intentionally writes diagnostics to stderr.
if (Test-Path Variable:PSNativeCommandUseErrorActionPreference) {
  $PSNativeCommandUseErrorActionPreference = $false
}
$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("dataguard-cli-tests-" + [guid]::NewGuid().ToString("N"))
[System.IO.Directory]::CreateDirectory($tempRoot) | Out-Null

function Write-TestFile([string]$Name, [string]$Content) {
  $path = Join-Path $tempRoot $Name
  [System.IO.File]::WriteAllText($path, $Content, [System.Text.UTF8Encoding]::new($false))
  return $path
}
function Assert-ExitCode([string]$Name, [int]$Expected, [string[]]$CliArgs) {
  # Windows PowerShell 5.1 turns redirected native stderr into ErrorRecords.
  # Temporarily use Continue so expected stderr does not abort this assertion.
  $previousPreference = $ErrorActionPreference
  try {
    $ErrorActionPreference = "Continue"
    $output = & moon run cmd/main -- @CliArgs 2>&1 | Out-String
    $actual = $LASTEXITCODE
  }
  finally {
    $ErrorActionPreference = $previousPreference
  }
  if ($actual -ne $Expected) {
    throw ($Name + ": expected exit " + $Expected + ", got " + $actual + "." + [Environment]::NewLine + $output)
  }
  Write-Host ("PASS " + $Name + " (exit " + $actual + ")")
}
function Assert-Version([string]$Expected) {
  $previousPreference = $ErrorActionPreference
  try {
    $ErrorActionPreference = "Continue"
    $output = & moon run cmd/main -- --version 2>&1 | Out-String
    $actual = $LASTEXITCODE
  }
  finally {
    $ErrorActionPreference = $previousPreference
  }
  $actualOutput = $output.Trim()
  if ($actual -ne 0 -or $actualOutput -ne $Expected) {
    throw ("CLI version mismatch: expected exit 0 and '" + $Expected + "', got exit " + $actual + " and '" + $actualOutput + "'.")
  }
  Write-Host ("PASS CLI version (" + $actualOutput + ")")
}
try {
  $dataValid = Write-TestFile "valid.json" '[{"id":"a"}]'
  $dataInvalid = Write-TestFile "invalid.json" '[{"id":1}]'
  $dataMalformed = Write-TestFile "malformed.json" '[{"id":]'
  $schemaValid = Write-TestFile "schema.json" '{"fields":{"id":{"type":"string","required":true}}}'
  $schemaInvalid = Write-TestFile "bad-schema.json" '{"fields":{},"unexpected":true}'
  $schemaMalformed = Write-TestFile "malformed-schema.json" '{"fields":'

  Assert-Version "DataGuard version 0.2.0"
  Assert-ExitCode "valid data" 0 @("check", $dataValid, $schemaValid)
  Assert-ExitCode "invalid data" 1 @("check", $dataInvalid, $schemaValid)
  Assert-ExitCode "invalid schema structure" 2 @("check", $dataValid, $schemaInvalid)
  Assert-ExitCode "invalid CLI format" 2 @("check", $dataValid, $schemaValid, "xml")
  Assert-ExitCode "missing data file" 3 @("check", (Join-Path $tempRoot "missing.json"), $schemaValid)
  Assert-ExitCode "malformed data JSON" 3 @("check", $dataMalformed, $schemaValid)
  Assert-ExitCode "malformed schema JSON" 3 @("check", $dataValid, $schemaMalformed)

  $reportDirectory = Join-Path $tempRoot "report-directory"
  [System.IO.Directory]::CreateDirectory($reportDirectory) | Out-Null
  Assert-ExitCode "report write failure" 3 @("check", $dataValid, $schemaValid, "--output", $reportDirectory)
  Write-Host "All DataGuard CLI exit-code tests passed."
}
finally {
  if (Test-Path $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
  Pop-Location
}
