[CmdletBinding()]
param(
    [ValidateSet('Status','Install','Update','Disable','Enable','Uninstall')]
    [string]$Action='Status',
    [string]$Game
)
$ErrorActionPreference='Stop'
if ([string]::IsNullOrWhiteSpace($Game)) {
    $install = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 1623730' -ErrorAction SilentlyContinue
    $Game = $install.InstallLocation
    if (!$Game -or !(Test-Path -LiteralPath $Game -PathType Container)) {
        throw 'Specify the game folder with -Game, e.g. -Game "D:\SteamLibrary\steamapps\common\Palworld".'
    }
}
$Game = (Resolve-Path -LiteralPath $Game).ProviderPath.TrimEnd('\')
$root=$Game
$ue=Join-Path $root 'Mods\NativeMods\UE4SS'
$mods=Join-Path $ue 'Mods'
$src=Join-Path $PSScriptRoot 'BaseBoxMerge'
$dst=Join-Path $mods 'BaseBoxMerge'
$store=Join-Path $root 'BaseBoxMerge-Backups'
$tag='.BaseBoxMerge-local'
$signature='BaseBoxMerge-Lua-Local-1'
$running=Get-Process -Name 'Palworld','Palworld-Win64-Shipping' -ErrorAction SilentlyContinue |
    Where-Object {!$_.Path -or $_.Path.StartsWith($root+'\',[StringComparison]::OrdinalIgnoreCase)}
function Assert-BoxMergePath([string]$Path) {
    $item=[IO.Path]::GetFullPath($Path)
    while ($item -ne $root) {
        if (!$item.StartsWith($root+'\',[StringComparison]::OrdinalIgnoreCase)) { throw "Outside game directory $Path" }
        if (Test-Path -LiteralPath $item) {
            $node=Get-Item -LiteralPath $item -Force
            if (($node.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $node.FullName -ne $item) { throw "Unexpected link $item" }
        }
        $item=Split-Path -Parent $item
    }
}
Assert-BoxMergePath $dst
Assert-BoxMergePath $store
$present=Test-Path -LiteralPath $dst
$owned=$present -and (Test-Path -LiteralPath "$dst\$tag") -and (Get-Content -LiteralPath "$dst\$tag" -Raw).Trim() -eq $signature
$loader=(Test-Path -LiteralPath "$ue\UE4SS.dll") -and (Test-Path -LiteralPath $mods)
$files=@('Info.json','Credits.txt','thumbnail.png')+@(Get-ChildItem -LiteralPath "$src\Scripts" -Filter '*.lua' -File | ForEach-Object {'Scripts\'+$_.Name})
function Test-BoxMergeFiles([string]$Dir) {
    foreach ($name in $files) {
        $f=Join-Path $Dir $name
        if (!(Test-Path -LiteralPath $f) -or (Get-FileHash -LiteralPath $f).Hash -ne (Get-FileHash -LiteralPath (Join-Path $src $name)).Hash) { return $false }
    }
    return $true
}
$enabled=Test-Path -LiteralPath "$dst\enabled.txt"
if($Action -eq 'Status'){
    [pscustomobject]@{GameRunning=[bool]$running;UE4SS=$loader;LocalInstall=$owned;Enabled=$enabled;Verified=($owned -and (Test-BoxMergeFiles $dst));Location=$dst}
    return
}
if ($running) { throw 'Save and exit Palworld before changing mods.' }
if (!(Test-Path -LiteralPath "$root\Pal\Binaries\Win64\Palworld-Win64-Shipping.exe")) { throw 'Expected a Palworld installation.' }
if ($present -and (!$owned -or (Test-Path -LiteralPath "$dst\.workshop.json"))) {throw 'Refusing to change another installation.'}
if ($Action -eq 'Install' -and $present) {throw 'Already installed. Use Update.'}
if ($Action -ne 'Install' -and !$owned) {throw 'No managed installation.'}
if ($present -and (Get-ChildItem -LiteralPath $dst -Recurse -Force -Attributes ReparsePoint)) { throw 'Linked file or folder in mod.' }
if ($Action -in 'Enable','Install','Update') {
    if (!$loader) {throw 'Start Palworld once with Workshop UE4SS enabled and then exit.'}
    $meta=Get-Content -LiteralPath "$src\Info.json" -Encoding UTF8 -Raw | ConvertFrom-Json
    if ($meta.PackageName -ne 'BaseBoxMerge' -or $meta.Dependencies -notcontains 'UE4SSExperimentalPW' -or $files -notcontains 'Scripts\main.lua') {throw 'Wrong package.'}
}
if ($Action -in 'Enable','Disable') {
    if ($enabled -and $Action -eq 'Disable') {Rename-Item -LiteralPath "$dst\enabled.txt" -NewName 'disabled.local'}
    if (!$enabled -and $Action -eq 'Enable') {Rename-Item -LiteralPath "$dst\disabled.local" -NewName 'enabled.txt'}
    return
}
$backup=Join-Path $store (Get-Date -Format 'yyyyMMdd-HHmmss-fffffff')
Assert-BoxMergePath $backup
New-Item -ItemType Directory -Path $backup -Force | Out-Null
$stage=Join-Path $backup 'stage'
$prior=Join-Path $backup 'previous'
function Move-BoxMergeFolder([string]$From,[string]$To) {
    Assert-BoxMergePath $From
    Assert-BoxMergePath $To
    if ($From -notin @($dst,$stage,$prior) -or $To -notin @($dst,$prior,"$backup\incomplete") -or (Test-Path -LiteralPath $To)) {throw 'Unexpected source or destination.'}
    if (Get-ChildItem -LiteralPath $From -Recurse -Force -Attributes ReparsePoint) { throw 'Unexpected linked file.' }
    Move-Item -LiteralPath $From -Destination $To
}
if ($Action -in 'Install','Update') {
    New-Item -Path "$stage\Scripts" -ItemType Directory -Force | Out-Null
    foreach ($name in $files) { Copy-Item -LiteralPath "$src\$name" -Destination "$stage\$name" }
    if (!(Test-BoxMergeFiles $stage)) {throw 'Stage verification failed.'}
    $flag=if ($present -and !$enabled) {'disabled.local'} else {'enabled.txt'}
    [IO.File]::WriteAllText("$stage\$flag",'')
    [IO.File]::WriteAllText("$stage\$tag",$signature)
}
$placed=$false
try {
    if ($present) {Move-BoxMergeFolder $dst $prior}
    if ($Action -ne 'Uninstall'){
        Move-BoxMergeFolder $stage $dst
        $placed=$true
        if (!(Test-BoxMergeFiles $dst)) {throw 'Final verification failed.'}
    }
} catch {
    if ($placed) {Move-BoxMergeFolder $dst "$backup\incomplete"}
    if (Test-Path -LiteralPath $prior) {Move-BoxMergeFolder $prior $dst}
    throw
}
Write-Output "Base Box Merge $Action complete. Backup folder $backup"
