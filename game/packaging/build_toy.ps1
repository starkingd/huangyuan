param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$build=Join-Path $root 'build'
$out=Join-Path $build 'toy'
[void](New-Item -Force -ItemType Directory -Path $out)
& $Godot --headless --path $root --export-release 'Huangyuan Toy' (Join-Path $out 'index.html')
if($LASTEXITCODE -ne 0){throw 'Godot export failed'}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'toy-save.js') -Destination (Join-Path $out 'toy-save.js') -Force
$files=@('index.html','index.js','toy-save.js','index.wasm','index.pck','index.png','index.icon.png',
  'index.apple-touch-icon.png','index.audio.worklet.js','index.audio.position.worklet.js') |
  ForEach-Object { Get-Item -LiteralPath (Join-Path $out $_) }
$size=($files | Measure-Object Length -Sum).Sum
if($size -gt 50000000 -or $files[0].Length -gt 1000000){throw 'Toy size limit exceeded'}
# Check the Godot 4.5 PCK v3 directory, not UID references inside resources.
$pack=[IO.File]::ReadAllBytes((Join-Path $out 'index.pck'))
if([BitConverter]::ToUInt32($pack,4) -ne 3){throw 'Unrecognized PCK version'}
$offset=[int][BitConverter]::ToUInt64($pack,32)
$entries=[Text.Encoding]::UTF8.GetString($pack,$offset,$pack.Length-$offset)
if(!$entries.Contains('main.tscn.remap') -or $entries -match 'demo/full_unlock|role_select\.tscn|tests/|packaging/|render-skills/|node_modules/|art/(sprites|gravel|hillside)\.png|music/[^/]+\.wav\.import'){throw 'Unexpected content'}
foreach($part in @('art/battle_stage.gdc','art/wayfarer.gdc','paper/wayfarer.glb.import','paper/theatre.gdc','paper/devices.gdc','paper/hinges.gdc','paper/cutouts.glb.import','paper/ink.gdshader','paper/echo.gdshader','paper/ground.gdshader','paper/NOTICE.txt')){
  if(!$entries.Contains($part)){throw "Missing paper dependency: $part"}
}
foreach($song in @('home','study','moss','dune','frost','siege','lord','flight')){
  if(!$entries.Contains("music/ink/$song.ogg.import")){throw "Missing soundtrack: $song"}
}
$zip=Join-Path $build 'Huangyuan-Toy.zip'
Compress-Archive -LiteralPath $files.FullName -DestinationPath $zip -Force
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive=[IO.Compression.ZipFile]::OpenRead($zip)
try {
  if($archive.Entries.Count -ne $files.Count){throw 'Wrong number of files'}
  foreach($f in $files){
    $entry=$archive.GetEntry($f.Name)
    if(!$entry -or $entry.Length -ne $f.Length){throw "Missing or truncated file: $($f.Name)"}
  }
} finally { $archive.Dispose() }
"Toy bytes: $size, compressed: $((Get-Item $zip).Length)"
