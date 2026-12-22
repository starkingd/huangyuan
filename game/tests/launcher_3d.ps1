param([Parameter(Mandatory=$true)][string]$Launcher)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Net.Http
[void][Reflection.Assembly]::LoadFrom((Resolve-Path -LiteralPath $Launcher).Path)
$dist=Split-Path -Parent (Resolve-Path -LiteralPath $Launcher).Path
$raw=[IO.File]::ReadAllBytes((Join-Path $dist 'latest.json'))
$release=[Updater]::Verify($raw)
if ($release.channel -ne 'huangyuan-3d') {throw 'Wrong channel'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('huangyuan-test-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
# Fail all HTTP requests without changing the system's network settings.
Add-Type -ReferencedAssemblies 'System.Net.Http.dll' -TypeDefinition @'
using System;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;
public class OfflineClientProbe : HttpMessageHandler {
    protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request,CancellationToken token){
        return Task.FromResult(new HttpResponseMessage(System.Net.HttpStatusCode.ServiceUnavailable));
    }
    public static Action<string,int> Report {get{return (s,i)=>{};}}
}
'@
$http=[Net.Http.HttpClient]::new([OfflineClientProbe]::new())
$http.BaseAddress=[Uri]'https://offline.invalid/'
$updater=[Updater]::new($http,$work,[OfflineClientProbe]::Report)
$manifest=Join-Path $work 'installed.json'
$engine=Join-Path $work ($release.engine.sha256+'.exe')
$pack=Join-Path $work ($release.game.sha256+'.pck')
try {
    [IO.File]::WriteAllBytes($manifest,$raw)
    Copy-Item -LiteralPath (Join-Path $env:APPDATA 'Godot/export_templates/4.5.1.stable/windows_release_x86_64.exe') -Destination $engine
    Copy-Item -LiteralPath (Join-Path $dist '../Huangyuan-3D.pck') -Destination $pack
    $files=$updater.Prepare([Threading.CancellationToken]::None,$true).GetAwaiter().GetResult()
    if ($files[0] -ne $engine -or $files[1] -ne $pack) {throw 'Offline install not reused'}
    $stream=[IO.File]::OpenWrite($pack)
    try {$stream.WriteByte(0)} finally {$stream.Dispose()}
    $rejected=$false
    try {[void]$updater.Prepare([Threading.CancellationToken]::None,$true).GetAwaiter().GetResult()} catch {$rejected=$true}
    if (-not $rejected) {throw 'Modified cache accepted'}
    $legacy=Join-Path $env:LOCALAPPDATA 'ElementalExpanseClient/releases/installed.json'
    if (Test-Path -LiteralPath $legacy) {
        $rejected=$false
        try {[void][Updater]::Verify([IO.File]::ReadAllBytes($legacy))} catch {$rejected=$true}
        if (-not $rejected) {throw 'Legacy manifest accepted'}
        Write-Output 'Legacy manifest rejected'
    }
    Write-Output 'Offline fallback OK; corrupt cache rejected'
} finally {
    $http.Dispose()
    foreach ($file in @($engine,$pack,$manifest,(Join-Path $work 'update.lock'))) {
        if (Test-Path -LiteralPath $file) {Remove-Item -LiteralPath $file}
    }
    [IO.Directory]::Delete($work)
}
