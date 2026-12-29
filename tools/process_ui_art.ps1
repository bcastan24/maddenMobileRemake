Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class ArtProcessor {
    public static void CropBoxAndSave(string srcPath, string dstPath, int left, int top, int right, int bottom, double rMul, double gMul, double bMul, bool desaturateFirst, int cornerRadius) {
        using (var srcBmp = new Bitmap(srcPath)) {
            int cw = right - left;
            int ch = bottom - top;
            var cropped = new Bitmap(cw, ch, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(cropped)) {
                g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
                g.DrawImage(srcBmp, new Rectangle(0, 0, cw, ch), new Rectangle(left, top, cw, ch), GraphicsUnit.Pixel);
            }
            var rect = new Rectangle(0, 0, cw, ch);
            var data = cropped.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int bytes = Math.Abs(data.Stride) * ch;
            byte[] buf = new byte[bytes];
            Marshal.Copy(data.Scan0, buf, 0, bytes);

            for (int y = 0; y < ch; y++) {
                for (int x = 0; x < cw; x++) {
                    int idx = y * data.Stride + x * 4;
                    // Rounded corner alpha mask
                    if (cornerRadius > 0) {
                        int dx = x < cornerRadius ? (cornerRadius - x) : (x > cw - 1 - cornerRadius ? x - (cw - 1 - cornerRadius) : 0);
                        int dy = y < cornerRadius ? (cornerRadius - y) : (y > ch - 1 - cornerRadius ? y - (ch - 1 - cornerRadius) : 0);
                        if (dx > 0 && dy > 0 && (dx * dx + dy * dy) > cornerRadius * cornerRadius) {
                            buf[idx + 3] = 0;
                            continue;
                        }
                    }
                    double r = buf[idx + 2];
                    double g = buf[idx + 1];
                    double b = buf[idx];
                    if (desaturateFirst) {
                        double lum = r * 0.30 + g * 0.59 + b * 0.11;
                        r = lum; g = lum; b = lum;
                    }
                    buf[idx + 2] = (byte)Math.Max(0, Math.Min(255, (int)(r * rMul)));
                    buf[idx + 1] = (byte)Math.Max(0, Math.Min(255, (int)(g * gMul)));
                    buf[idx]     = (byte)Math.Max(0, Math.Min(255, (int)(b * bMul)));
                }
            }
            Marshal.Copy(buf, 0, data.Scan0, bytes);
            cropped.UnlockBits(data);
            cropped.Save(dstPath, ImageFormat.Png);
            cropped.Dispose();
        }
    }

    public static void CropDarkOuterAndSave(string srcPath, string dstPath, int darkThreshold, double rMul, double gMul, double bMul, bool desaturateFirst, bool forceRoundedCorner) {
        using (var srcBmp = new Bitmap(srcPath)) {
            int w = srcBmp.Width;
            int h = srcBmp.Height;
            var bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(bmp)) {
                g.DrawImage(srcBmp, 0, 0, w, h);
            }

            var rect = new Rectangle(0, 0, w, h);
            var data = bmp.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int bytes = Math.Abs(data.Stride) * h;
            byte[] buf = new byte[bytes];
            Marshal.Copy(data.Scan0, buf, 0, bytes);

            int minX = w, minY = h, maxX = -1, maxY = -1;

            // Flood-remove exterior background from border edges
            bool[] visited = new bool[w * h];
            int[] queue = new int[w * h];
            int qHead = 0, qTail = 0;

            Action<int, int> tryEnqueue = (x, y) => {
                if (x < 0 || x >= w || y < 0 || y >= h) return;
                int p = y * w + x;
                if (visited[p]) return;
                int idx = y * data.Stride + x * 4;
                int b = buf[idx], g = buf[idx + 1], r = buf[idx + 2];
                if (r <= darkThreshold && g <= darkThreshold && b <= darkThreshold) {
                    visited[p] = true;
                    queue[qTail++] = p;
                }
            };

            for (int x = 0; x < w; x++) { tryEnqueue(x, 0); tryEnqueue(x, h - 1); }
            for (int y = 0; y < h; y++) { tryEnqueue(0, y); tryEnqueue(w - 1, y); }

            while (qHead < qTail) {
                int p = queue[qHead++];
                int x = p % w, y = p / w;
                int idx = y * data.Stride + x * 4;
                buf[idx + 3] = 0; // transparent outside
                tryEnqueue(x + 1, y);
                tryEnqueue(x - 1, y);
                tryEnqueue(x, y + 1);
                tryEnqueue(x, y - 1);
            }

            for (int y = 0; y < h; y++) {
                for (int x = 0; x < w; x++) {
                    int idx = y * data.Stride + x * 4;
                    byte a = buf[idx + 3];
                    if (a > 0) {
                        if (x < minX) minX = x;
                        if (x > maxX) maxX = x;
                        if (y < minY) minY = y;
                        if (y > maxY) maxY = y;

                        double r = buf[idx + 2];
                        double g = buf[idx + 1];
                        double b = buf[idx];
                        if (desaturateFirst) {
                            double lum = r * 0.30 + g * 0.59 + b * 0.11;
                            r = lum; g = lum; b = lum;
                        }
                        buf[idx + 2] = (byte)Math.Max(0, Math.Min(255, (int)(r * rMul)));
                        buf[idx + 1] = (byte)Math.Max(0, Math.Min(255, (int)(g * gMul)));
                        buf[idx]     = (byte)Math.Max(0, Math.Min(255, (int)(b * bMul)));
                    }
                }
            }

            Marshal.Copy(buf, 0, data.Scan0, bytes);
            bmp.UnlockBits(data);

            if (maxX <= minX || maxY <= minY) { minX = 0; minY = 0; maxX = w - 1; maxY = h - 1; }
            int cw = maxX - minX + 1;
            int ch = maxY - minY + 1;
            using (var cropped = new Bitmap(cw, ch, PixelFormat.Format32bppArgb)) {
                using (var g = Graphics.FromImage(cropped)) {
                    g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
                    g.DrawImage(bmp, new Rectangle(0, 0, cw, ch), new Rectangle(minX, minY, cw, ch), GraphicsUnit.Pixel);
                }
                cropped.Save(dstPath, ImageFormat.Png);
            }
            bmp.Dispose();
        }
    }
}
"@ -ReferencedAssemblies System.Drawing

$artDir = "C:\Users\messi\.gemini\antigravity\brain\fbbd3d98-7d1f-4290-abaa-d3e78278656d"
$cardsDir = "godot/GridironClassic/assets/cards"
$packsDir = "godot/GridironClassic/assets/packs"
$uiDir = "godot/GridironClassic/assets/ui"
$texDir = "godot/GridironClassic/assets/textures"

# Exact cropped beveled card frames (650x840 proportions with rounded metallic rim!)
[ArtProcessor]::CropBoxAndSave("$artDir/frame_elite_v2_1798506095822.jpg", "$cardsDir/frame_elite.png",  235, 138, 789, 886, 1.0, 1.0, 1.0, $false, 22)
[ArtProcessor]::CropBoxAndSave("$artDir/frame_gold_v2_1798506092409.jpg",  "$cardsDir/frame_gold.png",   188,  90, 836, 934, 1.0, 1.0, 1.0, $false, 16)
[ArtProcessor]::CropBoxAndSave("$artDir/frame_master_1798506082953.jpg",   "$cardsDir/frame_master.png", 206, 118, 818, 906, 1.0, 1.0, 1.0, $false, 24)
[ArtProcessor]::CropBoxAndSave("$artDir/frame_gold_v2_1798506092409.jpg",  "$cardsDir/frame_silver.png", 188,  90, 836, 934, 0.94, 0.98, 1.06, $true, 16)
[ArtProcessor]::CropBoxAndSave("$artDir/frame_gold_v2_1798506092409.jpg",  "$cardsDir/frame_bronze.png", 188,  90, 836, 934, 1.12, 0.72, 0.44, $true, 16)

# Tightly crop Pack Foils directly from .jpg artifacts + derive All-Pro & Welcome
[ArtProcessor]::CropDarkOuterAndSave("$artDir/pack_pro_foil_1798506073892.jpg",                    "$packsDir/pack_pro_foil.png",     22, 1.0, 1.0, 1.0, $false, $false)
[ArtProcessor]::CropDarkOuterAndSave("$artDir/pack_pro_foil_1798506073892.jpg",                    "$packsDir/pack_allpro_foil.png",  22, 1.35, 0.42, 0.42, $false, $false)
[ArtProcessor]::CropDarkOuterAndSave("$artDir/ultimate_freeze_pack_foil_1798506129994.jpg",        "$packsDir/pack_freeze_foil.png",  22, 1.0, 1.0, 1.0, $false, $false)
[ArtProcessor]::CropDarkOuterAndSave("$artDir/retro_legends_football_pack_foil_1798506133080.jpg", "$packsDir/pack_legends_foil.png", 22, 1.0, 1.0, 1.0, $false, $false)
[ArtProcessor]::CropDarkOuterAndSave("$artDir/pack_pro_foil_1798506073892.jpg",                    "$packsDir/pack_welcome_foil.png", 22, 0.48, 1.15, 0.65, $false, $false)

# Generate crisp 9-slice metallic chrome sprites & yardage ruler
function Save-GradientRect($path, $w, $h, $c1, $c2, $borderCol, $bottomStripe) {
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush([System.Drawing.Point]::new(0,0), [System.Drawing.Point]::new(0,$h), $c1, $c2)
    $g.FillRectangle($brush, 0, 0, $w, $h)
    $pen = New-Object System.Drawing.Pen $borderCol, 2
    $g.DrawRectangle($pen, 1, 1, $w-2, $h-2)
    # Subtle top specular gleam line
    $gleam = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(70, 255, 255, 255)), 1
    $g.DrawLine($gleam, 2, 2, $w-3, 2)
    if ($bottomStripe -ne $null) {
        $sb = New-Object System.Drawing.SolidBrush $bottomStripe
        $g.FillRectangle($sb, 0, $h-4, $w, 4)
        $sb.Dispose()
    }
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $gleam.Dispose(); $pen.Dispose(); $brush.Dispose(); $g.Dispose(); $bmp.Dispose()
}

Save-GradientRect "$uiDir/chrome_top_hud.png" 64 48 ([System.Drawing.Color]::FromArgb(255,44,50,60)) ([System.Drawing.Color]::FromArgb(255,18,21,27)) ([System.Drawing.Color]::FromArgb(255,70,79,94)) $null
Save-GradientRect "$uiDir/chrome_modal_light.png" 64 64 ([System.Drawing.Color]::FromArgb(255,240,244,248)) ([System.Drawing.Color]::FromArgb(255,204,212,222)) ([System.Drawing.Color]::FromArgb(255,118,128,142)) $null
Save-GradientRect "$uiDir/btn_metallic.png" 64 40 ([System.Drawing.Color]::FromArgb(255,64,72,84)) ([System.Drawing.Color]::FromArgb(255,28,33,40)) ([System.Drawing.Color]::FromArgb(255,115,126,142)) $null
Save-GradientRect "$uiDir/btn_green.png" 64 40 ([System.Drawing.Color]::FromArgb(255,34,158,78)) ([System.Drawing.Color]::FromArgb(255,17,102,48)) ([System.Drawing.Color]::FromArgb(255,88,228,136)) $null
Save-GradientRect "$uiDir/btn_blue.png" 64 40 ([System.Drawing.Color]::FromArgb(255,18,132,204)) ([System.Drawing.Color]::FromArgb(255,6,78,132)) ([System.Drawing.Color]::FromArgb(255,88,196,255)) $null
Save-GradientRect "$uiDir/btn_red.png" 64 40 ([System.Drawing.Color]::FromArgb(255,220,46,46)) ([System.Drawing.Color]::FromArgb(255,148,20,20)) ([System.Drawing.Color]::FromArgb(255,255,120,120)) $null

# Yardage ruler strip texture (1024x36 - crisp S21 light silver yardage ruler)
$ruler = New-Object System.Drawing.Bitmap 1024, 36
$rg = [System.Drawing.Graphics]::FromImage($ruler)
$rg.Clear([System.Drawing.Color]::FromArgb(255, 226, 232, 240))
$tickPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(220, 71, 85, 105)), 2
$font = New-Object System.Drawing.Font "Arial", 12, ([System.Drawing.FontStyle]::Bold)
$dBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(230, 30, 41, 59))
for ($i = 0; $i -le 100; $i += 2) {
    $x = [int]($i * 1024.0 / 100.0)
    $len = if ($i % 10 -eq 0) { 12 } else { 6 }
    $rg.DrawLine($tickPen, $x, 0, $x, $len)
    $rg.DrawLine($tickPen, $x, 35, $x, 35 - $len)
}
$nums = @(10,20,30,40,50,40,30,20,10)
for ($k = 0; $k -lt $nums.Count; $k++) {
    $nx = [int](($k + 1) * 1024.0 / 10.0) - 12
    $rg.DrawString("$($nums[$k])", $font, $dBrush, $nx, 9)
}
$orPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 234, 88, 12)), 4
$rg.DrawLine($orPen, 310, 0, 310, 36)
$blBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 3, 105, 161))
$rg.FillPolygon($blBrush, @([System.Drawing.Point]::new(414, 18), [System.Drawing.Point]::new(428, 10), [System.Drawing.Point]::new(428, 26)))
$ruler.Save("$uiDir/yardage_ruler.png", [System.Drawing.Imaging.ImageFormat]::Png)
$orPen.Dispose(); $blBrush.Dispose(); $font.Dispose(); $dBrush.Dispose(); $tickPen.Dispose(); $rg.Dispose(); $ruler.Dispose()

# 1024x2048 3D Mowed Turf Texture (natural stadium grass contrast like S22)
$turf = New-Object System.Drawing.Bitmap 1024, 2048
$tg = [System.Drawing.Graphics]::FromImage($turf)
$stripeH = 2048.0 / 24.0
for ($s = 0; $s -lt 24; $s++) {
    $col = if ($s % 2 -eq 0) { [System.Drawing.Color]::FromArgb(255, 38, 108, 42) } else { [System.Drawing.Color]::FromArgb(255, 48, 126, 50) }
    $b = New-Object System.Drawing.SolidBrush $col
    $tg.FillRectangle($b, 0, [float]($s * $stripeH), 1024, [float]($stripeH + 1))
    $b.Dispose()
}
# Micro grass grain speckles
$rng = [System.Random]::new(2016)
for ($gDot = 0; $gDot -lt 18000; $gDot++) {
    $gx = $rng.Next(0, 1024)
    $gy = $rng.Next(0, 2048)
    $shade = $rng.Next(18, 46)
    $turf.SetPixel($gx, $gy, [System.Drawing.Color]::FromArgb(255, $shade, $shade + 72, $shade + 12))
}
$linePen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(230, 248, 250, 252)), 4
$tg.DrawRectangle($linePen, 32, 0, 960, 2048)
for ($yIdx = 2; $yIdx -le 22; $yIdx++) {
    $ly = [int]($yIdx * $stripeH)
    $tg.DrawLine($linePen, 32, $ly, 992, $ly)
}
# Hash marks
for ($yd = 10; $yd -lt 110; $yd++) {
    $hy = [int]($yd * 2048.0 / 120.0)
    $tg.DrawLine($linePen, 404, $hy, 420, $hy)
    $tg.DrawLine($linePen, 604, $hy, 620, $hy)
}
# Crisp field yard numbers
$yFont = New-Object System.Drawing.Font "Impact", 38, ([System.Drawing.FontStyle]::Bold)
$yBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(220, 248, 250, 252))
for ($y10 = 10; $y10 -le 90; $y10 += 10) {
    $lbl = if ($y10 -le 50) { "$y10" } else { "$(100 - $y10)" }
    $ny = [int](2048 - (($y10 + 10) / 120.0) * 2048.0 - 28)
    $tg.DrawString($lbl, $yFont, $yBrush, 95, $ny)
    $tg.DrawString($lbl, $yFont, $yBrush, 865, $ny)
}
# Midfield 50-yard Gridiron Crest Shield
$midPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(230, 248, 250, 252)), 6
$midFill = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(215, 16, 48, 108))
$midPts = @(
  [System.Drawing.Point]::new(452, 956), [System.Drawing.Point]::new(572, 956),
  [System.Drawing.Point]::new(572, 1034), [System.Drawing.Point]::new(512, 1096),
  [System.Drawing.Point]::new(452, 1034)
)
$tg.FillPolygon($midFill, $midPts)
$tg.DrawPolygon($midPen, $midPts)
$midFnt = New-Object System.Drawing.Font "Impact", 32, ([System.Drawing.FontStyle]::Bold)
$sfMid = New-Object System.Drawing.StringFormat
$sfMid.Alignment = [System.Drawing.StringAlignment]::Center
$sfMid.LineAlignment = [System.Drawing.StringAlignment]::Center
$tg.DrawString("NFL", $midFnt, $yBrush, [System.Drawing.RectangleF]::new(452, 960, 120, 120), $sfMid)
$midFnt.Dispose(); $midFill.Dispose(); $midPen.Dispose(); $sfMid.Dispose()
$turf.Save("$texDir/field_turf_2k.png", [System.Drawing.Imaging.ImageFormat]::Png)
$yFont.Dispose(); $yBrush.Dispose(); $linePen.Dispose(); $tg.Dispose(); $turf.Dispose()
Write-Output "All cropped card frames, packs, 9-slice chrome, yardage ruler, and 2K turf texture saved."
