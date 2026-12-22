param([string]$Setup = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build/ElementalExpanse-Demo-Setup.exe'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$setupExe = (Resolve-Path -LiteralPath $Setup).Path
$reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ElementalExpanseDemo'
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) '五行边境 试玩版'
if ((Test-Path -LiteralPath $reg) -or (Test-Path -LiteralPath $menu)) {
    throw 'Existing demo installation detected: run the installer check in a clean Windows account.'
}
$sandbox = Join-Path $env:TEMP ('elemental-role-qa-'+[guid]::NewGuid())
$install = Join-Path $sandbox 'installed'
[void][IO.Directory]::CreateDirectory($sandbox)
$previousAppData = $env:APPDATA
try {
    $p = Start-Process -FilePath $setupExe -ArgumentList @('/S',"/D=$install") -PassThru -Wait -WindowStyle Hidden
    if ($p.ExitCode -ne 0 -or (Get-ItemProperty -LiteralPath $reg).InstallLocation -ne $install) { throw 'Install failed' }
    $game = Join-Path $install 'ElementalExpanse.exe'
    if (-not (Test-Path -LiteralPath (Join-Path $menu '五行边境.lnk'))) { throw 'Missing Start shortcut' }
    $env:APPDATA = $sandbox
    $env:ELEMENTAL_ROLE_QA = 'isolated'
    foreach ($probe in @('role_release','smoke')) {
        $script = (Resolve-Path (Join-Path $root "tests/$probe.gd")).Path
        $log = Join-Path $sandbox "$probe.log"
        $a = @('--headless','--quit-after','3000','--log-file',('"' + $log + '"'),'--script',('"' + $script + '"'))
        $p = Start-Process -FilePath $game -WorkingDirectory $install -ArgumentList $a -Wait -WindowStyle Hidden -PassThru
        Get-Content -LiteralPath $log -Encoding utf8 -Tail 5
        if ($p.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|: failed' -Quiet) -or -not (Select-String -LiteralPath $log -Pattern 'checks: passed' -Quiet)) { throw "Installed game failed $probe" }
    }
    $saveDir = Join-Path $sandbox 'Godot/app_userdata/Elemental Expanse'
    $hashes = @{}
    foreach ($name in @('logistics.cfg','traveler.cfg','showcase.cfg')) {
        $path = Join-Path $saveDir $name
        $hashes[$path] = (Get-FileHash -LiteralPath $path).Hash
    }
    $env:APPDATA = $previousAppData
    $p = Start-Process -FilePath (Join-Path $install 'UninstallDemo.exe') -ArgumentList '/S' -Wait -PassThru -WindowStyle Hidden
    if ($p.ExitCode -ne 0 -or (Test-Path -LiteralPath $game) -or (Test-Path -LiteralPath $reg) -or (Test-Path -LiteralPath $menu)) { throw 'Uninstall failed' }
    foreach ($path in $hashes.Keys) {
        if ((Get-FileHash -LiteralPath $path).Hash -ne $hashes[$path]) { throw 'Uninstall changed a character save' }
    }
    "Installer round trip: passed; setup, shortcuts, independent saves, uninstall, all three save hashes verified."
} finally {
    $env:APPDATA = $previousAppData
    Remove-Item Env:ELEMENTAL_ROLE_QA -ErrorAction SilentlyContinue
}
