Add-Type -AssemblyName System.Drawing
$catalog = Get-Content "godot/GridironClassic/data/seed_catalog.json" -Raw | ConvertFrom-Json
$teamMap = @{}
foreach ($t in $catalog.teams) { $teamMap[$t.abbr] = $t }

function Parse-Hex($hexStr) {
    $h = $hexStr.Replace("#", "")
    $r = [Convert]::ToInt32($h.Substring(0,2), 16)
    $g = [Convert]::ToInt32($h.Substring(2,2), 16)
    $b = [Convert]::ToInt32($h.Substring(4,2), 16)
    return [System.Drawing.Color]::FromArgb(255, $r, $g, $b)
}

function Mix-Color($c1, $c2, [double]$t) {
    $r = [int]($c1.R * (1 - $t) + $c2.R * $t)
    $g = [int]($c1.G * (1 - $t) + $c2.G * $t)
    $b = [int]($c1.B * (1 - $t) + $c2.B * $t)
    return [System.Drawing.Color]::FromArgb(255, $r, $g, $b)
}

$sfCenter = New-Object System.Drawing.StringFormat
$sfCenter.Alignment = [System.Drawing.StringAlignment]::Center
$sfCenter.LineAlignment = [System.Drawing.StringAlignment]::Center

# 1. Render 32 Team Shield Crests & 3D-Shaded Helmets
foreach ($t in $catalog.teams) {
    $pCol = Parse-Hex $t.primaryHex
    $sCol = Parse-Hex $t.secondaryHex
    $hiCol = Mix-Color $pCol ([System.Drawing.Color]::White) 0.35
    $dkCol = Mix-Color $pCol ([System.Drawing.Color]::Black) 0.45

    # Shield Crest (256x256)
    $cbmp = New-Object System.Drawing.Bitmap 256, 256
    $cg = [System.Drawing.Graphics]::FromImage($cbmp)
    $cg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $pts = @(
        [System.Drawing.Point]::new(28, 24),
        [System.Drawing.Point]::new(228, 24),
        [System.Drawing.Point]::new(228, 138),
        [System.Drawing.Point]::new(128, 236),
        [System.Drawing.Point]::new(28, 138)
    )
    $shieldPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $shieldPath.AddPolygon($pts)
    $grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush([System.Drawing.Point]::new(0, 20), [System.Drawing.Point]::new(0, 236), $hiCol, $dkCol)
    $cg.FillPath($grad, $shieldPath)
    $cg.SetClip($shieldPath)
    $stripeBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(110, $sCol.R, $sCol.G, $sCol.B))
    $cg.FillPolygon($stripeBrush, @([System.Drawing.Point]::new(0, 200), [System.Drawing.Point]::new(256, 40), [System.Drawing.Point]::new(256, 95), [System.Drawing.Point]::new(0, 255)))
    $cg.ResetClip()
    $rimPen = New-Object System.Drawing.Pen $sCol, 10
    $cg.DrawPath($rimPen, $shieldPath)
    $fnt = New-Object System.Drawing.Font "Impact", 68, ([System.Drawing.FontStyle]::Bold)
    $shBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(190, 0, 0, 0))
    $cg.DrawString($t.abbr, $fnt, $shBrush, [System.Drawing.RectangleF]::new(3, 5, 256, 235), $sfCenter)
    $cg.DrawString($t.abbr, $fnt, ([System.Drawing.Brushes]::White), [System.Drawing.RectangleF]::new(0, 0, 256, 235), $sfCenter)
    $cbmp.Save("godot/GridironClassic/assets/teams/$($t.abbr).png", [System.Drawing.Imaging.ImageFormat]::Png)
    $fnt.Dispose(); $shBrush.Dispose(); $rimPen.Dispose(); $stripeBrush.Dispose(); $grad.Dispose(); $shieldPath.Dispose(); $cg.Dispose(); $cbmp.Dispose()

    # 3D-Shaded Helmet (256x256)
    $hbmp = New-Object System.Drawing.Bitmap 256, 256
    $hg = [System.Drawing.Graphics]::FromImage($hbmp)
    $hg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $shellRect = [System.Drawing.Rectangle]::new(32, 28, 176, 168)
    $shellPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $shellPath.AddEllipse($shellRect)
    $pGrad = New-Object System.Drawing.Drawing2D.PathGradientBrush $shellPath
    $pGrad.CenterPoint = [System.Drawing.PointF]::new(95, 78)
    $pGrad.CenterColor = $hiCol
    $pGrad.SurroundColors = @($dkCol)
    $hg.FillPath($pGrad, $shellPath)
    $sPen = New-Object System.Drawing.Pen $sCol, 14
    $hg.DrawArc($sPen, 62, 30, 116, 150, -110, 65)
    # Team decal
    $decFnt = New-Object System.Drawing.Font "Impact", 36, ([System.Drawing.FontStyle]::Bold)
    $hg.DrawString($t.abbr, $decFnt, ([System.Drawing.Brushes]::White), [System.Drawing.RectangleF]::new(45, 72, 120, 70), $sfCenter)
    # Facemask bars
    $maskPen = New-Object System.Drawing.Pen $sCol, 8
    $maskPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $maskPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $hg.DrawLine($maskPen, 168, 124, 224, 134)
    $hg.DrawLine($maskPen, 164, 148, 228, 158)
    $hg.DrawLine($maskPen, 154, 170, 218, 180)
    $hg.DrawLine($maskPen, 198, 126, 200, 182)
    $hbmp.Save("godot/GridironClassic/assets/teams/helmet_$($t.abbr).png", [System.Drawing.Imaging.ImageFormat]::Png)
    $maskPen.Dispose(); $decFnt.Dispose(); $sPen.Dispose(); $pGrad.Dispose(); $shellPath.Dispose(); $hg.Dispose(); $hbmp.Dispose()
}

# 2. Render 160 Detailed Uniformed Player Bust Cutouts (offline fallback + Legends/2015 classics)
foreach ($p in $catalog.players) {
    $t = $teamMap[$p.teamAbbr]
    if (-not $t) { $t = $catalog.teams[0] }
    $pCol = Parse-Hex $t.primaryHex
    $sCol = Parse-Hex $t.secondaryHex
    $hiCol = Mix-Color $pCol ([System.Drawing.Color]::White) 0.35
    $dkCol = Mix-Color $pCol ([System.Drawing.Color]::Black) 0.50

    $pbmp = New-Object System.Drawing.Bitmap 256, 256
    $pg = [System.Drawing.Graphics]::FromImage($pbmp)
    $pg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

    # Shoulder Pads + Jersey Torso
    $torso = @(
        [System.Drawing.Point]::new(66, 124),
        [System.Drawing.Point]::new(190, 124),
        [System.Drawing.Point]::new(240, 162),
        [System.Drawing.Point]::new(212, 248),
        [System.Drawing.Point]::new(44, 248),
        [System.Drawing.Point]::new(16, 162)
    )
    $tPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $tPath.AddPolygon($torso)
    $tGrad = New-Object System.Drawing.Drawing2D.LinearGradientBrush([System.Drawing.Point]::new(0, 124), [System.Drawing.Point]::new(0, 248), $hiCol, $dkCol)
    $pg.FillPath($tGrad, $tPath)
    $tRim = New-Object System.Drawing.Pen $sCol, 5
    $pg.DrawPath($tRim, $tPath)

    # Shoulder sleeve stripes
    $sb = New-Object System.Drawing.SolidBrush $sCol
    $pg.FillRectangle($sb, 34, 146, 18, 42)
    $pg.FillRectangle($sb, 204, 146, 18, 42)

    # Bold Jersey Number
    $numFont = New-Object System.Drawing.Font "Impact", 64, ([System.Drawing.FontStyle]::Bold)
    $numShadow = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(200, 0, 0, 0))
    $pg.DrawString("$($p.jerseyNumber)", $numFont, $numShadow, [System.Drawing.RectangleF]::new(3, 144, 256, 98), $sfCenter)
    $pg.DrawString("$($p.jerseyNumber)", $numFont, ([System.Drawing.Brushes]::White), [System.Drawing.RectangleF]::new(0, 140, 256, 98), $sfCenter)

    # Player Helmet + Visor + Facemask
    $hRect = [System.Drawing.Rectangle]::new(78, 22, 100, 100)
    $hPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $hPath.AddEllipse($hRect)
    $hGrad = New-Object System.Drawing.Drawing2D.PathGradientBrush $hPath
    $hGrad.CenterPoint = [System.Drawing.PointF]::new(114, 48)
    $hGrad.CenterColor = $hiCol
    $hGrad.SurroundColors = @($dkCol)
    $pg.FillPath($hGrad, $hPath)
    # Center stripe + Dark Visor + Cage
    $pg.FillRectangle($sb, 121, 22, 14, 72)
    $visorBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(245, 16, 20, 28))
    $pg.FillRoundedRectangle
    $pg.FillRectangle($visorBrush, 96, 68, 64, 26)
    $cagePen = New-Object System.Drawing.Pen $sCol, 4
    $pg.DrawRectangle($cagePen, 94, 70, 68, 34)
    $pg.DrawLine($cagePen, 94, 87, 162, 87)
    $pg.DrawLine($cagePen, 128, 70, 128, 104)

    $pbmp.Save("godot/GridironClassic/assets/players/$($p.id).png", [System.Drawing.Imaging.ImageFormat]::Png)
    $cagePen.Dispose(); $visorBrush.Dispose(); $hGrad.Dispose(); $hPath.Dispose(); $numFont.Dispose(); $numShadow.Dispose(); $sb.Dispose(); $tRim.Dispose(); $tGrad.Dispose(); $tPath.Dispose(); $pg.Dispose(); $pbmp.Dispose()
}

Write-Output "Rendered 32 team crests, 32 helmets, and $($catalog.players.Count) player bust portraits."
