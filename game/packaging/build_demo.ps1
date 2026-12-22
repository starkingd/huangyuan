param(
    [Parameter(Mandatory=$true)][string]$Godot,
    [Parameter(Mandatory=$true)][string]$MakeNSIS
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$stage = Join-Path $root 'build/demo-release'
[void][IO.Directory]::CreateDirectory($stage)
$game = Join-Path $stage 'ElementalExpanse.exe'
$setup = Join-Path $root 'build/ElementalExpanse-Demo-Setup.exe'
& $Godot --headless --path $root --script res://tests/generate_showcase.gd
if ($LASTEXITCODE -ne 0) { throw 'Full unlock template generation failed' }
& $Godot --headless --path $root --export-release 'Windows Desktop' $game
if ($LASTEXITCODE -ne 0) { throw 'Godot export failed' }
& $MakeNSIS '/INPUTCHARSET' 'UTF8' '/V2' "/DGAME_EXE=$game" "/DSETUP_OUT=$setup" (Join-Path $PSScriptRoot 'demo.nsi')
if ($LASTEXITCODE -ne 0) { throw 'Installer build failed' }
Get-Item -LiteralPath $setup | Select-Object FullName,Length
