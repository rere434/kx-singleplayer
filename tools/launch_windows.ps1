[CmdletBinding(PositionalBinding=$false)]
param([string]$AssetRoot="",[string]$Godot="",[switch]$NoPicker,[string]$Slot="1",[switch]$Play)
$ErrorActionPreference="Stop"
$repo=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$localExe=Join-Path $repo "KXOffline.exe"
if ($Slot -cnotmatch '\A0?[1-6]\z') { Write-Host "Invalid -Slot. Select exactly one number from 1 to 6. No game launched."; exit 2 }
$runArgs=@("--save-slot="+$Slot)
if($Play){$runArgs+="--play"}
if($AssetRoot){$runArgs+=("--asset-root="+$AssetRoot)}
if(Test-Path -LiteralPath $localExe -PathType Leaf){
  if(-not (Test-Path -LiteralPath (Join-Path $repo "KXOffline.pck") -PathType Leaf)){
    Write-Host "KXOffline.pck is missing from the EXE folder. Extract both files from the same build."; exit 2
  }
  & $localExe -- @runArgs | Out-Host
  exit $LASTEXITCODE
}
if(-not (Test-Path -LiteralPath (Join-Path $repo "project.godot") -PathType Leaf)){
  Write-Host "project.godot is missing. Extract the complete source archive before starting."; exit 2
}
function Find-Engine([string]$candidate){
  if(-not $candidate){return $null}
  if(Test-Path -LiteralPath $candidate -PathType Leaf){return (Get-Item -LiteralPath $candidate).FullName}
  if($candidate -match '[\\/:]'){return $null}
  $cmd=Get-Command -Name $candidate -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if($cmd){return $cmd.Source}
  return $null
}
$exe=$null
if($Godot){
  $exe=Find-Engine $Godot
  if(-not $exe){Write-Host "The requested Godot executable could not be found."; exit 2}
} else {
  foreach($item in @($env:GODOT4,(Join-Path $repo "engine\godot.exe"),"godot4","godot")){
    $exe=Find-Engine $item
    if($exe){break}
  }
}
if(-not $exe){
  Write-Host "Godot 4.6 Standard is not on PATH. Select its Windows .exe (no install required)."
  if($NoPicker){exit 2}
  Add-Type -AssemblyName System.Windows.Forms
  $dlg=New-Object System.Windows.Forms.OpenFileDialog
  $dlg.Filter="Godot 4.6 Standard (*.exe)|*.exe"
  if($dlg.ShowDialog() -ne "OK"){exit 2}
  $exe=$dlg.FileName
}
$version=(& $exe --version | Out-String).Trim()
if($LASTEXITCODE -ne 0 -or ($version -and $version -notmatch '^4\.6([.\-]|$)')){
  Write-Host "This project needs Godot 4.6.x, found: $version"; exit 2
}
if(-not $version){Write-Host "No version text returned by GUI executable; please check it is Godot 4.6 Standard."}
& $exe --path $repo -- @runArgs | Out-Host
exit $LASTEXITCODE
