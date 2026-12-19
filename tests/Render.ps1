$ErrorActionPreference='Stop'
$dir=Join-Path (Split-Path -Parent $PSScriptRoot) 'art'
python "$PSScriptRoot\preview.py"
if ($LASTEXITCODE) { throw 'Mock HUD failed' }
Add-Type -AssemblyName System.Drawing
$draws=Get-Content -LiteralPath "$dir\draw.json" -Raw -Encoding utf8 | ConvertFrom-Json
$format=[Drawing.StringFormat]::GenericTypographic.Clone()
$format.LineAlignment=[Drawing.StringAlignment]::Center
$view=0
foreach ($d in $draws) {
    $op=$d[0]
    if ($op -eq 'view') {
        if ($view) { $bmp.Save("$dir\$view.png",[Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose() }
        $view=$d[1]
        $bmp=[Drawing.Bitmap]::new([int]$d[2],[int]$d[3])
        $g=[Drawing.Graphics]::FromImage($bmp)
        $g.SmoothingMode='AntiAlias'
        $g.TextRenderingHint='AntiAliasGridFit'
        $g.Clear([Drawing.Color]::FromArgb(40,71,83))
        continue
    }
    $color=[Drawing.Color]::FromArgb([Convert]::ToInt32($d[5],16))
    $b=[Drawing.SolidBrush]::new($color)
    [single]$x=$d[1]; [single]$y=$d[2]; [single]$w=$d[3]; [single]$h=$d[4]
    switch ($op) {
        'rect' { $g.FillRectangle($b,$x,$y,$w,$h) }
        'circle' { $g.FillEllipse($b,[single]($x-$w),[single]($y-$h),[single](2*$w),[single](2*$h)) }
        'diamond' { $g.FillPolygon($b,[Drawing.PointF[]]@([Drawing.PointF]::new($x-$w,$y),[Drawing.PointF]::new($x,$y-$h),[Drawing.PointF]::new($x+$w,$y),[Drawing.PointF]::new($x,$y+$h))) }
        'line' { $pen=[Drawing.Pen]::new($color,[single]$d[6]); $g.DrawLine($pen,$x,$y,$w,$h); $pen.Dispose() }
        default {
            $f=[Drawing.Font]::new('Microsoft YaHei UI',$w,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
            $format.Alignment=if($op -eq 'center') { 'Center' } else { 'Near' }
            $g.DrawString($d[6],$f,$b,[Drawing.PointF]::new($x,$y),$format)
            $f.Dispose()
        }
    }
    $b.Dispose()
}
$bmp.Save("$dir\$view.png",[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()

Copy-Item -LiteralPath "$dir\thumbnail.png" -Destination (Join-Path (Split-Path -Parent $PSScriptRoot) 'BaseBoxMerge\thumbnail.png')
