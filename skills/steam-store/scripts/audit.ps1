#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Store, [switch]$RequireReady)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=(Resolve-Path -LiteralPath $Store).Path
$listing=Get-Content -Raw -LiteralPath (Join-Path $root 'listing.json') | ConvertFrom-Json
$config=Get-Content -Raw -LiteralPath (Join-Path $root 'achievements.json') | ConvertFrom-Json
$spec=@{mainCapsule=1232,706;headerCapsule=920,430;smallCapsule=462,174;verticalCapsule=748,896
    libraryCapsule=600,900;libraryHeader=920,430;libraryHero=3840,1240;libraryLogo=1280,720
    communityIcon=184,184;clientIcon=256,256}
function Check-Png([string]$file,[int]$width,[int]$height,[bool]$alpha=$false){
    if($file -notmatch '^art/(?:[a-z0-9_-]+/)*[a-z0-9_-]+\.png$'){throw "Invalid asset path: $file"}
    $p=Join-Path $root $file
    $stream=[IO.File]::OpenRead($p)
    try{
        $b=[byte[]]::new(26)
        if($stream.Read($b,0,26) -ne 26 -or [BitConverter]::ToString($b,0,8) -ne '89-50-4E-47-0D-0A-1A-0A' -or
           [Text.Encoding]::ASCII.GetString($b,12,4) -ne 'IHDR'){throw "Invalid PNG header: $file"}
        $w=[Net.IPAddress]::NetworkToHostOrder([BitConverter]::ToInt32($b,16))
        $h=[Net.IPAddress]::NetworkToHostOrder([BitConverter]::ToInt32($b,20))
        if($w -ne $width -or $h -ne $height){throw "Wrong dimensions: $file ($w x $h)"}
        if($alpha -and $b[25] -notin 4,6){throw "Logo needs an alpha channel: $file"}
    } finally {$stream.Dispose()}
}
foreach($key in $spec.Keys){
    $a=$listing.assetsManifest.$key
    $w,$h=$spec[$key]
    if($key -eq 'libraryLogo' -and ($a.width -eq 1280 -or $a.height -eq 720)){$w=$a.width;$h=$a.height}
    if($a.width -ne $w -or $a.height -ne $h){throw "Incorrect manifest dimensions: $key"}
    Check-Png $a.file $w $h ($key -eq 'libraryLogo')
}
$seen=@{}
foreach($a in $listing.assetsManifest.screenshots){
    if($a.width -lt 1920 -or $a.height -lt 1080 -or $a.width*9 -ne $a.height*16){throw "Screenshot size: $($a.file)"}
    Check-Png $a.file $a.width $a.height
    $hash=(Get-FileHash -LiteralPath (Join-Path $root $a.file)).Hash
    if($seen[$hash]){throw "Repeated screenshot: $($a.file)"}
    $seen[$hash]=$true
}
if($seen.Count -lt 5){throw 'Need five distinct gameplay captures'}
if(!$listing.shortDescription -or $listing.shortDescription.Length -gt 300 -or $listing.tagsSuggested.Count -gt 20){throw 'Check listing limits'}
if($listing.achievementsProposed -ne $config.achievements.Count){throw 'Achievement count mismatch'}
$names=@{}
foreach($a in @($config.achievements)+@($config.stats)){
    if($a.apiName -notmatch '^[A-Za-z0-9_]+$' -or $names[$a.apiName]){throw "Invalid or duplicate API name: $($a.apiName)"}
    $names[$a.apiName]=$true
}
foreach($a in $config.achievements){
    Check-Png $a.icon 256 256
    Check-Png $a.iconGray 256 256
}
foreach($file in 'listing.en.md','listing.zh-CN.md'){
    if(!(Test-Path -LiteralPath (Join-Path $root $file) -PathType Leaf)){throw "Missing $file"}
}
if(Get-ChildItem -LiteralPath $root -Recurse -File -Force | Where-Object Name -in 'steam_appid.txt','steam_api.dll','steam_api64.dll','libsteam_api.so','libsteam_api.dylib'){throw 'Remove development or Valve files from store materials'}
"PASS: $($spec.Count) assets, $($seen.Count) screenshots, $($config.achievements.Count) achievement pairs, $($config.stats.Count) stats (static checks only)"
if($listing.pendingManual.Count){
    "Manual review outstanding: $($listing.pendingManual.Count)"
    if($RequireReady){throw 'Pending manual tasks; not ready for release'}
}
