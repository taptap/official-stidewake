# Use the Runtime paired with the newest local, fully installed editor.
$ErrorActionPreference = "Stop"
$versions = "C:\Maker\UrhoXEditor-beta.8\UrhoXEditor1\versions"
$build = Get-ChildItem -LiteralPath $versions -Directory | ForEach-Object {
    $manifest = Join-Path $_.FullName "urhox-editor-build.json"
    if ((Test-Path $manifest) -and (Test-Path "$($_.FullName)\UrhoXRuntime.exe") -and (Test-Path "$($_.FullName)\UrhoXEditor.exe")) {
        $info = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
        if ($info.version -match '^(\d+\.\d+\.\d+)(?:-beta\.(\d+))?$') {
            [pscustomobject]@{ Version=[version]$Matches[1]; Stable=[int](-not $Matches[2]); Beta=[int]$Matches[2]; Build=$info.build_id; Path=$_.FullName }
        }
    }
} | Sort-Object Version,Stable,Beta,Build -Descending | Select-Object -First 1
if (!$build) { throw "UrhoX Editor not found at $versions" }
$game=$PSScriptRoot.Replace('\','/')
$bin=$build.Path.Replace('\','/')
$exe=Join-Path $build.Path "UrhoXRuntime.exe"
$launch=@("scripts/main.lua","-engine_project=$game","-tapcode_dir=$game","-tool_mode","-w","-ap","$bin;$game","-p","ResCache;Res;CoreData;Data;.;assets;scripts","-deferred","-skip_login")
Write-Host "TIDEWAKE | $exe"
Push-Location -LiteralPath $PSScriptRoot
try { & $exe @launch @args } finally { Pop-Location }
