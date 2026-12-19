[CmdletBinding()]
param([string]$Scratch=[IO.Path]::GetTempPath())
$ErrorActionPreference='Stop'
$project=Split-Path -Parent $PSScriptRoot
$ver=(Get-Content -LiteralPath "$project\BaseBoxMerge\Info.json" -Encoding UTF8 -Raw | ConvertFrom-Json).Version
$job=Join-Path (Resolve-Path -LiteralPath $Scratch).ProviderPath ("BBM-fixture-"+[Guid]::NewGuid().ToString("N"))
$fake=Join-Path $job "mock game"
$loader=Join-Path $fake "Mods\NativeMods\UE4SS"
$source=Join-Path $job 'unpacked'
New-Item -ItemType Directory -Path "$fake\Pal\Binaries\Win64","$loader\Mods\Neighbour",$source -Force | Out-Null
[IO.File]::WriteAllText("$fake\Pal\Binaries\Win64\Palworld-Win64-Shipping.exe",'')
[IO.File]::WriteAllText("$loader\UE4SS.dll",'')
[IO.File]::WriteAllText("$loader\Mods\Neighbour\enabled.txt",'untouched')
Expand-Archive -LiteralPath "$project\dist\BaseBoxMerge-$ver-Local.zip" -DestinationPath $source
function Invoke-MockBoxInstaller([string]$Operation) {
    & "$source\Manage-BaseBoxMerge.ps1" -Game $fake -Action $Operation
}
function Assert-MockBoxState([bool]$Present,[bool]$Enabled) {
    $state=Invoke-MockBoxInstaller Status
    if ($state.GameRunning -or !$state.UE4SS -or $state.LocalInstall -ne $Present -or $state.Enabled -ne $Enabled -or $state.Verified -ne $Present) {throw 'Unexpected mock installer state'}
    if ([IO.File]::ReadAllText("$loader\Mods\Neighbour\enabled.txt") -ne 'untouched') {throw 'Modified another mod'}
}
Assert-MockBoxState $false $false
Invoke-MockBoxInstaller Install | Out-Null
Assert-MockBoxState $true $true
Invoke-MockBoxInstaller Disable
Assert-MockBoxState $true $false
Invoke-MockBoxInstaller Update | Out-Null
Assert-MockBoxState $true $false
Invoke-MockBoxInstaller Enable
Assert-MockBoxState $true $true
Invoke-MockBoxInstaller Uninstall | Out-Null
Assert-MockBoxState $false $false
$priors=@(Get-ChildItem -LiteralPath "$fake\BaseBoxMerge-Backups" -Directory | Where-Object {Test-Path -LiteralPath "$($_.FullName)\previous\Scripts\main.lua"})
if ($priors.Count -ne 2) {throw 'Missing backup'}
New-Item -Path "$loader\Mods\BaseBoxMerge" -ItemType Directory | Out-Null
$refused=$false
try { Invoke-MockBoxInstaller Update | Out-Null }
catch { if ($_.Exception.Message -match "another installation") {$refused=$true} else {throw} }
if (!$refused) { throw 'Unexpected overwrite of foreign installation' }
Write-Output "PASS local archive lifecycle, disabled update, backups, other mods and ownership guard. Test data $job"
