$ErrorActionPreference = 'Stop'

$envFile = Join-Path $PSScriptRoot 'windows\.env'
$executable = Join-Path $PSScriptRoot 'windows\pg_tileserv.exe'

if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) {
    throw "Environment file not found: $envFile"
}

if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw "Executable not found: $executable. Build it first using the instructions in README.md."
}

$settings = @{}
$lineNumber = 0

foreach ($line in Get-Content -LiteralPath $envFile) {
    $lineNumber++
    $line = $line.Trim()

    if (-not $line -or $line.StartsWith('#')) {
        continue
    }

    if ($line -notmatch '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
        throw "Invalid entry in $envFile at line $lineNumber."
    }

    $name = $Matches[1]
    $value = $Matches[2].Trim()
    if (($value.StartsWith('"') -and $value.EndsWith('"')) -or
        ($value.StartsWith("'") -and $value.EndsWith("'"))) {
        $value = $value.Substring(1, $value.Length - 2)
    }

    if ($name -notin @('DATABASE_URL', 'TS_HTTPPORT')) {
        throw "Unsupported setting '$name' in $envFile at line $lineNumber."
    }

    if ($settings.ContainsKey($name)) {
        throw "Duplicate setting '$name' in $envFile."
    }

    $settings[$name] = $value
}

if (-not $settings['DATABASE_URL']) {
    throw "DATABASE_URL must be set in $envFile."
}

$env:DATABASE_URL = $settings['DATABASE_URL']
if ($settings.ContainsKey('TS_HTTPPORT')) {
    $env:TS_HTTPPORT = $settings['TS_HTTPPORT']
}
else {
    Remove-Item Env:TS_HTTPPORT -ErrorAction SilentlyContinue
}

& $executable
if ($LASTEXITCODE -ne 0) {
    throw "pg_tileserv exited with code $LASTEXITCODE."
}
