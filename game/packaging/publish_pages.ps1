param(
    [string]$ProjectName = ('wuxing-bianjing-' + [guid]::NewGuid().ToString('N').Substring(0,8)),
    [string]$Wrangler
)
$ErrorActionPreference = 'Stop'
if ($ProjectName -notmatch '^[a-z0-9][a-z0-9-]{1,50}[a-z0-9]$') { throw 'Invalid Pages project name.' }
if (-not $Wrangler) {
    $installed = Get-Command wrangler.cmd -ErrorAction SilentlyContinue
    if ($installed) { $Wrangler = $installed.Source }
    else {
        $cached = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'npm-cache/_npx') -Filter wrangler.cmd -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $cached) { throw 'Install Cloudflare Wrangler or pass -Wrangler with its path.' }
        $Wrangler = $cached.FullName
    }
}
$root = Split-Path $PSScriptRoot -Parent
$stage = Join-Path ([IO.Path]::GetTempPath()) ('elemental-publish-' + [guid]::NewGuid())
Expand-Archive -LiteralPath (Join-Path $root 'build/ElementalExpanse-Pages.zip') -DestinationPath $stage
& $Wrangler whoami *> $null
if ($LASTEXITCODE -ne 0) {
    & $Wrangler login --device --browser --scopes account:read user:read pages:write
    if ($LASTEXITCODE -ne 0) { throw 'Cloudflare authorization was not completed. Nothing was published.' }
}
# Create first: do not overwrite an existing project on a name collision.
& $Wrangler pages project create $ProjectName --production-branch main
if ($LASTEXITCODE -ne 0) { throw 'Could not create a new Pages project. No upload attempted.' }
& $Wrangler pages deploy $stage --project-name $ProjectName --branch main
if ($LASTEXITCODE -ne 0) { throw "Deployment failed. Project: $ProjectName" }
$url = "https://$ProjectName.pages.dev"
for ($attempt = 0; $attempt -lt 5; $attempt++) {
    & node (Join-Path $PSScriptRoot 'verify_pages.cjs') $url
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Play: $url/"
        Write-Host "iPhone: $url/install.mobileconfig"
        return
    }
    if ($attempt -lt 4) { Start-Sleep -Seconds 4 }
}
throw "Deployed but not verified: $url"
