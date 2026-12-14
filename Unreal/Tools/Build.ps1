# Run from a developer PowerShell with a C++ toolchain, Windows SDK and .NET Framework SDK.
param(
    [string] $Engine = "F:/Epic/UE_5.9/Engine",
    [string] $Blender = "C:/Program Files/Blender Foundation/Blender 4.3/blender.exe",
    [string] $Godot = "$env:USERPROFILE/tools_godot451/bin/Godot_v4.5.1-stable_win64_console.exe",
    [switch] $Package,
    [switch] $Inspect
)
$ErrorActionPreference = 'Stop'
$env:PYTHONUTF8 = '1'
$env:OPENBLAS_NUM_THREADS = '1'
$Station = Split-Path -Parent $PSScriptRoot
$Game = Join-Path $Station 'SewerShift.uproject'
$Bake = Join-Path $Station Bake
$Editor = Join-Path $Engine Binaries/Win64/UnrealEditor-Cmd.exe
function Confirm-StationResult([string]$Activity) {
    if ($LASTEXITCODE -ne 0) {throw "$Activity failed ($LASTEXITCODE)"}
}
[IO.Directory]::CreateDirectory($Bake) | Out-Null
[IO.Directory]::CreateDirectory("$Station/Content/Fonts") | Out-Null
Copy-Item -LiteralPath "$Station/../ui/type/ShiftSansSC.ttf" -Destination "$Station/Content/Fonts"
& $Godot --headless --path "$Station/.." -s Unreal/Tools/transfer.gd --quit-after 1
Confirm-StationResult 'Workshop and menu graphics'
if (!(Test-Path -LiteralPath "$Bake/StationLogo.png")) {throw 'Menu artwork unavailable'}
foreach ($tool in @('duels','finish','sounds')) {
    & py "$PSScriptRoot/$tool.py"
    Confirm-StationResult $tool
}
foreach ($tool in @('foundry','keeper')) {
    & $Blender -b --factory-startup -t 4 --python-exit-code 1 --python "$PSScriptRoot/$tool.py" -- export
    Confirm-StationResult $tool
}
& "$Engine/Build/BatchFiles/Build.bat" SewerShiftEditor Win64 Development "-Project=$Game" -NoHotReload -WaitMutex -MaxParallelActions=4
Confirm-StationResult 'Editor'
if(Test-Path -LiteralPath "$Station/Content/Generated"){
    $Previous = Join-Path $Bake ("Previous-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    if ((Resolve-Path -LiteralPath "$Station/Content/Generated").Path -ne [IO.Path]::GetFullPath("$Station/Content/Generated")) {throw 'Unexpected Generated directory'}
    Move-Item -LiteralPath "$Station/Content/Generated" -Destination $Previous
}
& $Editor $Game -run=pythonscript "-script=$PSScriptRoot/import_station.py" -unattended -nullrhi -nosound -nosplash -nop4 -corelimit=10 -stdout
Confirm-StationResult 'Import'
if ((Get-Content "$Bake/report.txt" -Tail 1) -ne 'IMPORT OK') {throw 'Import incomplete'}
if ($Inspect) {
    & $Editor $Game -game -RenderOffscreen -NoScreenMessages -unattended -nosound -nosplash -nop4 -corelimit=10 -windowed -ResX=1440 -ResY=810 "-ShiftProbe=$Bake"
    Confirm-StationResult 'Capture'
}
if ($Package) {
    & "$Engine/Build/BatchFiles/RunUAT.bat" BuildCookRun "-project=$Game" -noP4 -utf8output -unattended -platform=Win64 -clientconfig=Shipping -skipbuildeditor -nocompileeditor -cook -pak -iostore -compressed -stage -archive "-archivedirectory=$Station/Builds" -build -ubtargs="-MaxParallelActions=4" -AdditionalCookerOptions="-unattended -RenderOffscreen -nosound -corelimit=10"
    Confirm-StationResult 'Package'
}
