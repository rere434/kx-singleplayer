param([string]$AssetRoot="",[string]$Godot="")
$ErrorActionPreference="Stop"
$repo=(Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$localExe=Join-Path $repo "KXOffline.exe"
$argv=@()
if($AssetRoot){$argv+=("--asset-root="+$AssetRoot)}
if(Test-Path $localExe){ & $localExe -- @argv; exit $LASTEXITCODE }
$candidates=@($Godot,$env:GODOT4, (Join-Path $repo "engine\godot.exe"),"godot4","godot")
$exe=$null
foreach($item in $candidates){ if(-not $item){continue};$c=Get-Command $item -ErrorAction SilentlyContinue;if($c){$exe=$c.Source;break} }
if(-not $exe){Write-Host "Godot 4.6 Standard is not on PATH. Select its Windows .exe (no installation required)."; Add-Type -AssemblyName System.Windows.Forms; $dlg=New-Object System.Windows.Forms.OpenFileDialog;$dlg.Filter="Godot 4.6 Standard (*.exe)|*.exe";if($dlg.ShowDialog() -ne "OK"){exit 2};$exe=$dlg.FileName}
if(-not $exe){exit 2}
$version=(& $exe --version | Out-String).Trim()
if($version -and $version -notmatch '^4\.6([.\-]|$)'){Write-Host "This project targets Godot 4.6.x, found $version"; exit 2}
& $exe --path $repo -- @argv
exit $LASTEXITCODE
