[CmdletBinding()]
param(
    [string]$BdsPath = 'C:\Program Files (x86)\Embarcadero\Studio\17.0',
    [string]$Boss4DPath
)

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$rsvarsPath = Join-Path $BdsPath 'bin\rsvars.bat'
$outputPath = Join-Path $projectRoot 'test-bin'

if (-not (Test-Path -LiteralPath $rsvarsPath)) {
    throw "Delphi environment not found: $rsvarsPath"
}

if ($Boss4DPath) {
    if (-not (Test-Path -LiteralPath $Boss4DPath)) {
        throw "Boss4D executable not found: $Boss4DPath"
    }

    & $Boss4DPath install --no-ide
    if ($LASTEXITCODE -ne 0) {
        throw "Boss4D dependency installation failed with exit code $LASTEXITCODE."
    }
}

$horseSource = Get-ChildItem (Join-Path $projectRoot 'modules') -Directory |
    Where-Object Name -Like 'horse-*' |
    Select-Object -First 1 |
    ForEach-Object { Join-Path $_.FullName 'src' }

if (-not $horseSource) {
    throw 'Horse dependency not found. Run Boss4D install or pass -Boss4DPath.'
}

New-Item -ItemType Directory -Force -Path $outputPath | Out-Null

$sourcePath = Join-Path $projectRoot 'src'
$testSourcePath = Join-Path $PSScriptRoot 'src'
$compilerArguments = @(
    '-B'
    '-Q'
    '-NS"System;Xml;Data;Web;Soap;Winapi;System.Win"'
    "-U`"$sourcePath;$horseSource`""
    "-E`"$outputPath`""
    "-N`"$outputPath`""
    'Tests.dpr'
) -join ' '
$compileCommand = "call `"$rsvarsPath`" && cd /d `"$testSourcePath`" && dcc32 $compilerArguments"

cmd.exe /d /c $compileCommand
if ($LASTEXITCODE -ne 0) {
    throw "Delphi test compilation failed with exit code $LASTEXITCODE."
}

& (Join-Path $outputPath 'Tests.exe')
if ($LASTEXITCODE -ne 0) {
    throw "Unit tests failed with exit code $LASTEXITCODE."
}
