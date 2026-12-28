param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference = 'Stop'
$game = Split-Path -Parent $PSScriptRoot
$source = Join-Path $game 'build/toy'
$dest = Join-Path (Split-Path -Parent $game) 'docs/play'
# Share the single-player game, but never initialize the platform SDK on Pages.
& (Join-Path $PSScriptRoot 'build_toy.ps1') -Godot $Godot
$html = [IO.File]::ReadAllText((Join-Path $source 'index.html'))
if (!$html.Contains('<html lang="zh-CN">') -or !$html.Contains("dataset.save === 'local'")) {
    throw 'Web shell is missing the local saves option.'
}
$html = $html.Replace('<html lang="zh-CN">','<html lang="zh-CN" data-save="local">')
[void](New-Item -ItemType Directory -Force -Path $dest)
foreach ($file in @('index.js','index.pck','index.wasm','index.png','index.icon.png',
                    'index.apple-touch-icon.png','index.audio.worklet.js','index.audio.position.worklet.js')) {
    Copy-Item -LiteralPath (Join-Path $source $file) -Destination $dest -Force
}
[IO.File]::WriteAllText((Join-Path $dest 'index.html'), $html, [Text.UTF8Encoding]::new($false))
Write-Output "Local-save web build: $dest"
