# Assembles the Rewards page from the matched layers at the board's pixel size (1672x941), using the game's
# Community Chest steps, social cards and codes (client/Screens/Rewards.luau, shared/Data/Codes.luau) and
# FredokaOne. Writes the mock, a pair with the board and a 50/50 blend.
#   mock-rewards.ps1            (writes to assets/art/ui/layers/_mock-rewards*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-rewards.png"
if (-not $Out) { $Out = "$L\_mock-rewards.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-rewards-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-rewards-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $brown = C "#3e2818"; $gold = C "#ffe27a"; $navy = C "#0d2f52"; $x = [char]0xD7
function Ico($n) { Img "$I\$n.png" }
function Lyr($n) { Img "$L\$n.png" }

# --- panel, title, close (same bounds as the other pages)
DrawOpaque (Lyr "shop-panel") 118 95 1432 818
Draw (Lyr "title-sign") (834 - 254.5) 3 509 170
$tcx = PillUnit (Lyr "rw-gift") 82 86 "Rewards" 62 $brown 834 96 14
Draw (Lyr "title-wave") ($tcx - 80) 126 160 24
Fit (Lyr "close-button") 1494 128 128 128

# Layout: the panel's inner edges are x 177..1488 and its bottom frame starts at y 867; everything keeps a 16 px
# margin inside that (x 193..1472, y up to 851). Three bands, 14 apart: banner 162..322, cards 336..736, code 750..851.

# --- Community Chest banner (1279x160): title | steps line, prizes, rope track | chest with the n / 3 pill
DrawCapped (Lyr "chest-banner") 193 162 1279 160
Text "Community" 383 217 44 $white $navy 300; Text "Chest" 383 267 44 $white $navy 300
$pen = New-Object System.Drawing.Pen ((C "#e8f4ff")), 4; $pen.StartCap = 'Round'; $pen.EndCap = 'Round'; $g.DrawLine($pen, 562, 186, 562, 298)
# Middle column: the banner's blue face is y 169..314 here, so its inside (12 px padding) is 181..302. Three rows, 10 apart:
# steps line 181..205 | prize line 215..249 (icons 34 tall) | rope track 259..303 (44 tall).
Text "Do all 3 to open it:" 588 193 26 $white $navy 0 "left"
$ji = Lyr "rw-jig"; $jw = 34 * $ji.Width / $ji.Height; $px = 588; FitOpaque $ji ($px + $jw / 2) 232 $jw 34; $px += $jw + 8
Text "Glow Jig ${x}10" $px 232 29 $gold $navy 0 "left"; $px += (TextW "Glow Jig ${x}10" 29) + 12
Text "and" $px 232 23 $white $navy 0 "left"; $px += (TextW "and" 23) + 12
FitOpaque (Lyr "rw-coin") ($px + 15) 232 30 30; $px += 38
Text "10M coins" $px 232 29 $gold $navy 0 "left"
# steps in game order: group, discord, tiktok. Discord's code is redeemed, the others aren't.
$done = @($false, $true, $false); $trH = 44; $trW = $trH * 882 / 120; $trX = 588
DrawOpaque (Lyr "rope-track") $trX (281 - $trH / 2) $trW $trH
# node centres measured on rope-track (882 wide: 60.5, 438.5, 819.5); the done node covers the whole empty node
$fr = @(0.0686, 0.4972, 0.9291); $nd = $trH * 1.02
for ($s = 0; $s -lt 3; $s++) { if ($done[$s]) { FitOpaque (Lyr "node-done") ($trX + $trW * $fr[$s]) 281 $nd $nd } }FitOpaque (Lyr "rw-chest") 1330 218 160 112
DrawOpaque (Lyr "pill-slate") 1264 266 132 44
Text "$(($done | Where-Object { $_ }).Count) / 3" 1330 288 26 $white $null

# --- four social cards, 310x400, 13 apart from x 193. Measured card frame (at 310x400): header ribbon ends at +62,
# cream inside is x +8..+302 and down to +393. Inside the cream: 14 px padding, 12 px between rows.
#   chip hangs off the ribbon (+66..+98) | picture box +110..+259 | prize line +259..+293 | button +305..+379
# Every picture is fitted to the same 140 px height; every button has an icon, as on the board, all 32 px tall.
$cards = @(
  @("green", "#1f5a12", "Like + Favorite", "IN GAME", "rw-like", $null, "Helps the game grow.", "teal", "Favorite", "rw-star"),
  @("purple", "#3a1a63", "Join the Group", "ROBLOX", "rw-group", "rw-lure", "Golden Lure ${x}2", "grey", "Soon", "rw-lock"),
  @("blue", "#0e3a73", "Join our Discord", "DISCORD", "rw-discord", "rw-lure", "Golden Lure ${x}3", "lime", "Claimed", "rw-check"),
  @("pink", "#6a1240", "Follow on TikTok", "TIKTOK", "rw-tiktok", "rw-clover", "2$x Luck 30 min", "teal", "Enter code", "rw-code"))
for ($c = 0; $c -lt 4; $c++) { $k = $cards[$c]; $cx0 = 193 + $c * 323; $cy0 = 336; $mx = $cx0 + 155
  DrawOpaque (Lyr "social-card-$($k[0])") $cx0 $cy0 310 400
  Text $k[2] $mx ($cy0 + 31) 26 $white (C $k[1]) 196
  DrawOpaque (Lyr "tag-dark") ($mx - 64) ($cy0 + 66) 128 32; Text $k[3] $mx ($cy0 + 82) 17 $white $null 108
  FitOpaque (Lyr $k[4]) $mx ($cy0 + 184.5) 266 140
  if ($k[5]) { $pi = Lyr $k[5]; $pw = 32 * $pi.Width / $pi.Height; $tw = TextW $k[6] 24; $x0 = $mx - ($pw + 8 + $tw) / 2; FitOpaque $pi ($x0 + $pw / 2) ($cy0 + 276) $pw 32; Text $k[6] ($x0 + $pw + 8) ($cy0 + 276) 24 $ink $null 0 "left" }
  else { Text $k[6] $mx ($cy0 + 276) 23 $ink $null 266 }
  DrawOpaque (Lyr "btn-pill-$($k[7])") ($cx0 + 22) ($cy0 + 305) 266 74
  $bs = C $(switch ($k[7]) { "teal" { "#0b4a52" } "grey" { "#3a3a3a" } "lime" { "#2f5a12" } })
  $bi = Lyr $k[9]; $null = PillUnit $bi (32 * $bi.Width / $bi.Height) 32 $k[8] 29 $bs $mx ($cy0 + 340) 10 }
# --- code bar: full width like the banner and cards (1279x101). Inside the rivets: ticket 96, field, Redeem 300,
# with 16 px gaps and 20 px margins.
DrawCapped (Lyr "code-plank") 193 750 1279 101
FitOpaque (Lyr "rw-ticket") 316 800 104 74
DrawCapped (Lyr "code-field") 382 771 697 58
Text "ENTER A CODE" 730 800 30 (C "#a39584") $null
DrawOpaque (Lyr "btn-redeem") 1095 762 300 76
$ri = Lyr "rw-check"; $null = PillUnit $ri (36 * $ri.Width / $ri.Height) 36 "Redeem" 34 (C "#1f4a10") 1245 800 12
$g.Dispose(); $bmp.Save($Out)

$rf = Img $ref
$pair = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pair); $p2.Clear((C "#141e28")); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($rf, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$ft = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold)
$p2.DrawString("Board", $ft, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("Mock from matched layers", $ft, [System.Drawing.Brushes]::White, 848, 4); $p2.Dispose(); $pair.Save($PairOut); $pair.Dispose()
$bl = New-Object System.Drawing.Bitmap $W, $H; $g3 = [System.Drawing.Graphics]::FromImage($bl); $g3.DrawImage($rf, 0, 0, $W, $H)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$g3.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia); $g3.Dispose(); $bl.Save($BlendOut); $bl.Dispose()
$rf.Dispose(); $bmp.Dispose(); "ok $Out"
