$ProgressPreference='SilentlyContinue'
$log='E:\AppDataMoved\Temp\opencode\pack_log.txt'
function L($m){ Add-Content -Path $log -Value ('[{0}] {1}' -f (Get-Date -Format HH:mm:ss), $m) -Encoding UTF8 }
L '=== PACK START ==='
$seven='E:\AppDataMoved\tools\7-Zip\7z.exe'
$sfx='E:\AppDataMoved\tools\7-Zip\7z.sfx'
$cfg='E:\AppDataMoved\Temp\opencode\sfx_config.txt'
$bundle='E:\AppDataMoved\Temp\opencode\HD7670_AI_Bundle'
$arc='E:\AppDataMoved\Temp\opencode\bundle.7z'
$out='E:\HD7670_AI_Bundle_Installer.exe'

# clean old partial
Remove-Item $arc -Force -ErrorAction SilentlyContinue
Remove-Item $out -Force -ErrorAction SilentlyContinue

# 1. archive
L 'archiving...'
& $seven a -t7z -mx=5 -y $arc "$bundle\*" 2>&1 | Out-String | ForEach-Object { L $_ }
$arcSize=if(Test-Path $arc){[math]::Round((Get-Item $arc).Length/1MB,1)}else{0}
L ('archive done size=' + $arcSize + 'MB')

# 2. verify archive integrity
$vt=& $seven t $arc 2>&1 | Out-String
L ('verify: ' + (($vt -split "`n") | Select-Object -Last 3) -join ' ')
if($vt -notmatch 'Everything is Ok'){ L 'WARNING: archive verify failed' }

# 3. build SFX
L 'building exe...'
$fs=[System.IO.File]::Create($out)
foreach($p in @($sfx,$cfg,$arc)){
  $b=[System.IO.File]::ReadAllBytes($p)
  $fs.Write($b,0,$b.Length)
}
$fs.Close()
L ('EXE DONE size=' + [math]::Round((Get-Item $out).Length/1MB,1) + 'MB')
L '=== PACK END ==='
