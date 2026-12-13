# Build only the Four Seas texture and UI assets from art/wx_huajuan.
# Run from PowerShell with ffmpeg and Python on PATH.
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath (Split-Path -Path $PSScriptRoot -Parent)
try {
    foreach ($p in @('mod_wuxia/gfx/ui/perks','mod_wuxia/gfx/ui/events','mod_wuxia/brushes')) {
        New-Item -Path $p -ItemType Directory -Force | Out-Null
    }

    $names = @('pair','lone','turn','guard','rush','tide','heart','cloth','seal')
    $left = @(0,416,828)
    $top = @(6,419,832)
    for($i = 0; $i -lt 9; $i++) {
        $x = $left[$i%3]
        $y = $top[[Math]::Floor($i/3)]
        $file = 'mod_wuxia/gfx/ui/perks/wx_breath_'+$names[$i]+'.png'
        ffmpeg -nostdin -v error -y -i 'art/wx_huajuan/wx_breath.png' -vf "crop=412:412:${x}:${y},scale=62:62:flags=lanczos,format=rgba,pad=64:64:1:1:color=black@0" -frames:v 1 -update 1 $file
        if ($LASTEXITCODE -ne 0) {throw $file}
    }

    ffmpeg -nostdin -v error -filter_complex_threads 1 -y -i 'art/wx_huajuan/wx_breath_trails.png' -filter_complex '[0:v]format=rgba,scale=504:504:flags=lanczos,format=rgba,vflip,split[left][copy];[copy]hflip[right];[left][right]hstack=inputs=2,pad=1024:512:8:4:color=black@0[tex]' -map '[tex]' -frames:v 1 -update 1 'mod_wuxia/gfx/wx_breath_trails_0.png'
    if ($LASTEXITCODE -ne 0) { throw 'Could not pack wx_breath_trails' }

    $names = @('escort','sword','guard','monk','herb','ember')
    for($i=0;$i -lt 6;$i++) {
      $x=($i%3)*512+3
      $y=[math]::Floor($i/3)*512+3
      $name=$names[$i]
      $spec = "crop=506:506:${x}:${y}"
      ffmpeg -nostdin -v error -y -i 'art/wx_huajuan/wx_wayfarers.png' -vf "$spec,scale=203:203:flags=lanczos,format=rgba,pad=207:207:2:2:color=0x231912" -frames:v 1 -update 1 "mod_wuxia/gfx/ui/events/wx_origin_$name.png"
      if ($LASTEXITCODE -ne 0) {throw $name}
      ffmpeg -nostdin -v error -y -i 'art/wx_huajuan/wx_wayfarers.png' -vf "$spec,scale=420:420:flags=lanczos,format=rgba" -frames:v 1 -update 1 "mod_wuxia/gfx/ui/events/wx_guest_$name.png"
      if ($LASTEXITCODE -ne 0) {throw $name}
    }

    $names = @('escort','sword','guard','monk','herb','ember')
    for($i=0;$i -lt 6;$i++) {
      $x=($i%3)*512+3
      $y=[math]::Floor($i/3)*512+3
      $name=$names[$i]
      $spec = "crop=506:506:${x}:${y}"
      ffmpeg -nostdin -v error -y -i 'art/wx_huajuan/wx_oaths.png' -vf "$spec,scale=420:420:flags=lanczos,format=rgba" -frames:v 1 -update 1 "mod_wuxia/gfx/ui/events/wx_oath_$name.png"
      if ($LASTEXITCODE -ne 0) {throw $name}
    }

    ffmpeg -nostdin -v error -y -i 'art/wx_huajuan/wx_apprentice.png' -vf "scale=420:420:flags=lanczos,format=rgba" -frames:v 1 -update 1 "mod_wuxia/gfx/ui/events/wx_apprentice.png"
    if ($LASTEXITCODE -ne 0) { throw 'Could not pack wx_apprentice' }

    $plates = @(
      @{ Key='green'; Cut=@(0,170,340,512,681,852,1024); Biomes=@('grass','grass_hills','forest','autumn','needles','swamp') },
      @{ Key='ice'; Cut=@(0,177,345,511,676,843,1024); Biomes=@('tundra','tundra_hills','snow','snow_hills','forest_snow','mountains') },
      @{ Key='dust'; Cut=@(0,170,340,511,681,852,1024); Biomes=@('steppe','steppe_hills','desert','desert_hills','oasis','quarry') }
    )
    New-Item -ItemType Directory -Path 'mod_wuxia/gfx/ui/engage' -Force | Out-Null
    foreach ($plate in $plates) {
      $source = 'art/wx_huajuan/wx_engage_' + $plate.Key + '.png'
      for ($row=0; $row -lt 6; $row++) {
        $y = $plate.Cut[$row]+3
        $hh = $plate.Cut[$row+1]-$plate.Cut[$row]-6
        for ($col=0; $col -lt 2; $col++) {
          $key = $plate.Biomes[$row] + @('','_night')[$col]
          $x = 44+768*$col
          ffmpeg -nostdin -hide_banner -v error -y -i $source -vf "crop=680:${hh}:${x}:${y},scale=321:88:flags=lanczos,format=rgba,pad=325:92:2:2:color=0x2e1a10" -frames:v 1 -update 1 "mod_wuxia/gfx/ui/engage/wx_engage_$key.png"
          if ($LASTEXITCODE -ne 0) { throw $key }
        }
      }
    }

    $names = @('bandit_thug','bandit_raider','bandit_poacher','bandit_marksman','militia','militia_ranged','militia_veteran','militia_captain','footman_veteran','billman','arbalester','sergeant','nomad_01','nomad_02','nomad_03','nomad_04')
    $cutsX=@(2,308,625,950,1254)
    $cutsY=@(1,306,624,938,1254)
    New-Item -Path 'mod_wuxia/gfx/ui/orientation' -ItemType Directory -Force | Out-Null
    for ($n=0; $n -lt $names.Count; $n++){
      $row=[math]::Floor($n/4)
      $col=$n%4
      $x=$cutsX[$col]; $y=$cutsY[$row]
      $w=$cutsX[$col+1]-$x; $h=$cutsY[$row+1]-$y
      $icon = 'mod_wuxia/gfx/ui/orientation/wx_' + $names[$n] + '_orientation.png'
      ffmpeg -nostdin -hide_banner -v error -y -i 'art/wx_huajuan/wx_scouts.png' -vf "crop=${w}:${h}:${x}:${y},scale=44:44:flags=lanczos,format=rgba,pad=46:46:1:1:color=black@0" -frames:v 1 -update 1 $icon
      if ($LASTEXITCODE -ne 0){ throw $icon }
    }

    $cuts = @(0,258,543,799,1024)
    $keys = @('crane','home','light','rain')
    for($row=0;$row -lt 4;$row++) {
      $y = $cuts[$row]+3
      $h = $cuts[$row+1]-$y-3
      for ($col=0; $col -lt 2; $col++){
        $side = @('left','right')[$col]
        $sourceWidth = [Math]::Min(768,$h*3)
        $x = $col*(1536-$sourceWidth)
        $target = 'mod_wuxia/gfx/ui/engage/wx_return_'+$keys[$row]+'_'+$side+'.png'
        ffmpeg -nostdin -v error -y -i 'art/wx_huajuan/wx_return.png' -vf "crop=${sourceWidth}:${h}:${x}:${y},scale=432:144:flags=lanczos,format=rgba" -frames:v 1 -update 1 $target
        if ($LASTEXITCODE -ne 0) {throw $target}
      }
    }

    python -B tools/wx_breath_brushes.py
    if ($LASTEXITCODE -ne 0) { throw 'Could not write the brush index' }
} finally {
    Pop-Location
}
