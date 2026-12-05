param(
    [string]$Html = '.\index.html',
    [int]$MaxSize = 900,        # longest side in pixels
    [int]$Quality = 82,         # JPEG quality
    [int]$TimeoutSec = 20,
    [string]$Folder = 'fly-photos'   # new folder, kept separate from the old photos/images folders
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$Html      = (Resolve-Path $Html).Path
$dir       = Split-Path $Html
$photosDir = Join-Path $dir $Folder
$outHtml   = Join-Path $dir 'index.new.html'
$report    = Join-Path $dir 'photo-download-failures.csv'
New-Item -ItemType Directory -Force -Path $photosDir | Out-Null

$utf8 = New-Object System.Text.UTF8Encoding($false)
$text = [IO.File]::ReadAllText($Html, $utf8)

# Find the SHARED_PHOTOS block
$start = $text.IndexOf('const SHARED_PHOTOS')
if ($start -lt 0) { throw 'SHARED_PHOTOS not found in index.html' }
$end = $text.IndexOf('});', $start)
$block = $text.Substring($start, $end - $start)

$rx = [regex]'(?m)^\s*("(?:[^"\\]|\\.)*"):\s*"(https?://[^"]+)"'
$matches_ = $rx.Matches($block)
Write-Host "Found $($matches_.Count) linked photos." -ForegroundColor Cyan

function Save-Jpeg($srcPath, $dstPath) {
    $img = [System.Drawing.Image]::FromFile($srcPath)
    try {
        $scale = [Math]::Min(1.0, $MaxSize / [double][Math]::Max($img.Width, $img.Height))
        $nw = [Math]::Max(1, [int]($img.Width  * $scale))
        $nh = [Math]::Max(1, [int]($img.Height * $scale))
        $bmp = New-Object System.Drawing.Bitmap($nw, $nh)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.Clear([System.Drawing.Color]::White)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($img, 0, 0, $nw, $nh)
        $g.Dispose()
        $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
        $ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
        $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]$Quality)
        $bmp.Save($dstPath, $codec, $ep)
        $bmp.Dispose()
    } finally { $img.Dispose() }
}

$used = @{}
$failed = New-Object System.Collections.ArrayList
$ok = 0
$i = 0

foreach ($m in $matches_) {
    $i++
    $key = [regex]::Unescape($m.Groups[1].Value.Trim('"'))
    $url = $m.Groups[2].Value
    Write-Progress -Activity 'Downloading photos' -Status "$i / $($matches_.Count)  $key" -PercentComplete (100 * $i / $matches_.Count)

    $slug = ($key.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
    if (-not $slug) { $slug = 'fly' }
    $base = $slug; $n = 2
    while ($used.ContainsKey($slug)) { $slug = "$base-$n"; $n++ }
    $used[$slug] = $true

    $existing = Get-ChildItem -Path $photosDir -Filter "$slug.*" -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($existing) {
        $rel = "$Folder/$($existing.Name)"
        $block = $block.Replace($m.Value, $m.Value.Replace($url, $rel))
        $ok++
        continue
    }

    $tmp = Join-Path $photosDir ('_tmp_' + [guid]::NewGuid().ToString('N'))
    try {
        $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec $TimeoutSec -OutFile $tmp -PassThru -Headers @{ 'User-Agent' = 'Mozilla/5.0' }
        $ct  = ([string]$r.Headers['Content-Type']).ToLower()
        $len = (Get-Item $tmp).Length
        if ($ct -notmatch '^image/') { throw "not an image ($ct)" }
        if ($len -lt 1500)           { throw "too small ($len bytes)" }

        if ($ct -match 'webp') {
            $final = Join-Path $photosDir "$slug.webp"
            Move-Item -Force $tmp $final
        } else {
            $final = Join-Path $photosDir "$slug.jpg"
            try { Save-Jpeg $tmp $final }
            catch { throw "could not process image ($($_.Exception.Message))" }
        }
        $rel = "$Folder/$(Split-Path -Leaf $final)"
        $block = $block.Replace($m.Value, $m.Value.Replace($url, $rel))
        $ok++
    } catch {
        [void]$failed.Add([pscustomobject]@{ Fly = $key; Reason = $_.Exception.Message; Url = $url })
    } finally {
        if (Test-Path $tmp) { Remove-Item -Force $tmp -ErrorAction SilentlyContinue }
    }
    Start-Sleep -Milliseconds 150
}

# Write the patched file (original index.html is not touched)
$newText = $text.Substring(0, $start) + $block + $text.Substring($end)
[IO.File]::WriteAllText($outHtml, $newText, $utf8)

Write-Host ""
Write-Host "Downloaded and linked: $ok of $($matches_.Count)" -ForegroundColor Green
if ($failed.Count -gt 0) {
    $failed | Export-Csv -NoTypeInformation -Encoding UTF8 $report
    Write-Host "Failed (these keep their original web link): $($failed.Count)" -ForegroundColor Yellow
    $failed | Format-Table Fly, Reason -AutoSize
    Write-Host "Failure report: $report"
}
# Verify every local path in the new file really exists
$missing = 0
$pat = '"(' + [regex]::Escape($Folder) + '/[^"]+)"'
foreach ($mm in [regex]::Matches($newText, $pat)) {
    if (-not (Test-Path (Join-Path $dir $mm.Groups[1].Value))) { $missing++ }
}
Write-Host "Missing local files referenced by new page: $missing" -ForegroundColor $(if ($missing -eq 0) { 'Green' } else { 'Red' })
$left = ([regex]'https?://').Matches($block).Count
Write-Host "Photo entries still using outside links: $left"
$mb = [Math]::Round(((Get-ChildItem $photosDir -File | Measure-Object Length -Sum).Sum / 1MB), 1)
Write-Host "photos folder size: $mb MB"
Write-Host "New file: $outHtml"
Write-Host "Next: open index.new.html in a browser to check, then rename it to index.html and commit it together with the $Folder folder."
