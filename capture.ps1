param([Parameter(Mandatory=$true)][string]$OutFile,[string]$WatchFolder)
$ErrorActionPreference='Stop'
$items=@{}
function Put-ItemValue($id,$value){ if ($value) { $items[$id]=[string]$value } }
foreach($key in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall','HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall')){
 if(Test-Path $key){ Get-ChildItem $key | ForEach-Object {
  $v=Get-ItemProperty $_.PSPath
  if ($v.DisplayName){ Put-ItemValue "app/$key/$($v.PSChildName)" "$($v.DisplayName) | $($v.DisplayVersion) | $($v.InstallLocation)" }
 }}
}
Get-CimInstance Win32_Service | ForEach-Object { Put-ItemValue "service/$($_.Name)" "$($_.StartMode) | $($_.PathName)" }
Get-CimInstance Win32_StartupCommand | ForEach-Object { Put-ItemValue "startup/$($_.Location)/$($_.Name)" $_.Command }
$env:Path.Split(';') | ForEach-Object {if($_){Put-ItemValue "path/$_" $_}}
$ws=New-Object -ComObject WScript.Shell
foreach($folder in @('DesktopDirectory','StartMenu','CommonStartMenu','CommonDesktopDirectory')){
 $root=[Environment]::GetFolderPath($folder)
 if($root -and (Test-Path $root)){Get-ChildItem $root -Recurse -Filter '*.lnk' -File -ErrorAction SilentlyContinue | ForEach-Object {Put-ItemValue "shortcut/$($_.FullName)" ($ws.CreateShortcut($_.FullName)).TargetPath}}
}
if($WatchFolder){
 $root=Get-Item -LiteralPath $WatchFolder
 if(!$root.PSIsContainer){throw "WatchFolder must be a directory"}
 Get-ChildItem -LiteralPath $root.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object {
  Put-ItemValue "file/$($_.FullName)" "$($_.Length) | $($_.LastWriteTimeUtc.Ticks)"
 }
}
$os=Get-CimInstance Win32_OperatingSystem
$cpu=Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
$top=@(Get-Process|Sort-Object WorkingSet64 -Descending|Select-Object -First 5 -Property Name,@{Name='MiB';Expression={[math]::Round($_.WorkingSet64/1MB)}})
$data=@{time=[DateTime]::UtcNow.ToString('o');build=$os.BuildNumber;items=$items;cpu=[double]$cpu.PercentProcessorTime;ram=[math]::Round(100*(1-$os.FreePhysicalMemory/$os.TotalVisibleMemorySize),2);top=$top}
$file=[IO.Path]::GetFullPath($OutFile)
$stream=[IO.File]::Open($file,[IO.FileMode]::CreateNew)
try{$bytes=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Depth 6));$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
