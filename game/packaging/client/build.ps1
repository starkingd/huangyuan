param([Parameter(Mandatory=$true)][string]$Godot,
      [string]$Engine="$env:APPDATA/Godot/export_templates/4.5.1.stable/windows_release_x86_64.exe",
      [switch]$InitializeKey,
      [switch]$ThreeD)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$build=Join-Path $root 'build'
$id='ElementalExpanse.ClientRelease.v1'
$public=Join-Path $PSScriptRoot 'release-public.xml'
$type=[Security.Cryptography.CngKey]
if (-not $type::Exists($id)){
    if (-not $InitializeKey -or (Test-Path -LiteralPath $public)){throw 'The original Windows release signing key is required.'}
    $options=[Security.Cryptography.CngKeyCreationParameters]::new()
    $options.Parameters.Add([Security.Cryptography.CngProperty]::new('Length',[BitConverter]::GetBytes(3072),0))
    $key=$type::Create([Security.Cryptography.CngAlgorithm]::Rsa,$id,$options)
}else{$key=$type::Open($id)}
$rsa=[Security.Cryptography.RSACng]::new($key)
$pub=$rsa.ToXmlString($false)
if(Test-Path -LiteralPath $public){
    if([IO.File]::ReadAllText($public) -cne $pub){throw 'Unexpected release signing key.'}
}elseif($InitializeKey){[IO.File]::WriteAllText($public,$pub)}else{throw 'Missing pinned public key.'}
$out=Join-Path $build ('client-release-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($out)
$name=if($ThreeD){'Huangyuan-3D'}else{'ElementalExpanse-Client'}
$preset=if($ThreeD){'Huangyuan 3D Offline'}else{'Windows Desktop'}
$flags=@()
$channel=@()
if($ThreeD){
    $flags+='/define:HUANGYUAN_3D'
    $channel+='huangyuan-3d'
}
$pack=Join-Path $build ($name+'.pck')
& $Godot --headless --path $root --export-pack $preset $pack | Out-Host
if($LASTEXITCODE -ne 0){throw 'Client export failed.'}
$launcher=Join-Path $out ($name+'.exe')
$compiler="$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe"
& $compiler @flags /nologo /optimize+ /target:winexe /platform:x64 /codepage:65001 /reference:System.Net.Http.dll /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Web.Extensions.dll "/resource:$public,release-key" "/out:$launcher" (Join-Path $PSScriptRoot 'Launcher.cs')
if($LASTEXITCODE -ne 0){throw 'Launcher compilation failed.'}
$manifest=& node (Join-Path $PSScriptRoot 'assets.cjs') $Engine $pack $out ([DateTime]::UtcNow.ToString('yyyy.MM.dd.HHmm')) @channel
if($LASTEXITCODE -ne 0){throw 'Could not prepare update assets.'}
$payload=[Text.Encoding]::UTF8.GetBytes($manifest)
$signature=$rsa.SignData($payload,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
$envelope=@{payload=[Convert]::ToBase64String($payload);signature=[Convert]::ToBase64String($signature)}|ConvertTo-Json -Compress
[IO.File]::WriteAllText((Join-Path $out 'latest.json'),$envelope)
[IO.File]::WriteAllText((Join-Path $out '_headers'),"/latest.json`n  Cache-Control: no-store`n/$name.exe`n  Content-Disposition: attachment; filename=$name.exe`n  Cache-Control: no-cache`n/assets/*`n  Cache-Control: public, max-age=31536000, immutable`n")
[IO.File]::WriteAllText((Join-Path $out '_redirects'),"/ /$name.exe 302`n")
if(-not $ThreeD){
    Copy-Item -LiteralPath $launcher -Destination (Join-Path $build 'ElementalExpanse-Client.exe') -Force
    Copy-Item -LiteralPath $launcher -Destination (Join-Path $build 'ElementalExpanse-Coop.exe') -Force
}
$rsa.Dispose()
$key.Dispose()
Write-Output $out
