$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$dir=Join-Path ([IO.Path]::GetTempPath()) ('elemental-signed-fixture-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
$rsa=[Security.Cryptography.RSACng]::new(2048)
try{
    $public=Join-Path $dir 'test-key.xml'
    [IO.File]::WriteAllText($public,$rsa.ToXmlString($false))
    $engine=Join-Path $dir 'engine'
    $pack=Join-Path $dir 'game'
    [IO.File]::WriteAllText($engine,'fixture engine')
    foreach($v in 1,2){
        [IO.File]::WriteAllText($pack,"fixture data $v")
        $stage=Join-Path $dir "v$v"
        $json=& node (Join-Path $root 'packaging/client/assets.cjs') $engine $pack $stage "1.$v"
        if($LASTEXITCODE){throw 'Fixture build failed'}
        $raw=[Text.Encoding]::UTF8.GetBytes($json)
        $sig=$rsa.SignData($raw,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
        [IO.File]::WriteAllText((Join-Path $stage 'latest.json'),(@{payload=[Convert]::ToBase64String($raw);signature=[Convert]::ToBase64String($sig)}|ConvertTo-Json -Compress))
    }
    $out=Join-Path $dir 'check.exe'
    & "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /codepage:65001 /main:TestClientUpdate /reference:System.Net.Http.dll /reference:System.Web.Extensions.dll /reference:System.Drawing.dll /reference:System.Windows.Forms.dll "/resource:$public,release-key" "/out:$out" (Join-Path $root 'packaging/client/Launcher.cs') (Join-Path $PSScriptRoot 'client_update.cs')
    if($LASTEXITCODE){throw 'Test compilation failed'}
    & $out (Join-Path $dir 'v1') (Join-Path $dir 'v2')
    if($LASTEXITCODE){throw 'Upgrade test failed'}
}finally{
    $rsa.Dispose()
    $resolved=(Resolve-Path -LiteralPath $dir).Path
    if([IO.Path]::GetDirectoryName($resolved) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($resolved) -match '^elemental-signed-fixture-[a-f0-9]{32}$'){
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
