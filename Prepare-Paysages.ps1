[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $CreditsPath,
    [string] $OriginalDirectory = (Join-Path $PSScriptRoot '.local/paysages-4k/originaux'),
    [string] $OutputDirectory = (Join-Path $PSScriptRoot '.local/paysages-4k/uhd')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing.Common

$ids = @('001', '002', '004', '005', '006', '010', '012')
$credits = Get-Content -LiteralPath $CreditsPath
$width = 3840
$height = 2160
$OriginalDirectory = [IO.Path]::GetFullPath($OriginalDirectory)
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
if ($OriginalDirectory -eq $OutputDirectory) { throw 'Les originaux et les images préparées doivent utiliser deux dossiers distincts.' }
$null = New-Item -ItemType Directory -Force $OriginalDirectory, $OutputDirectory
$jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'

# Use sRGB luminance weights and a small lift to the midtones.
$saturation = 1.16
$contrast = 1.025
$red = .2126 * (1 - $saturation)
$green = .7152 * (1 - $saturation)
$blue = .0722 * (1 - $saturation)
$color = [Drawing.Imaging.ColorMatrix]::new()
$color.Matrix00 = ($red + $saturation) * $contrast
$color.Matrix01 = $color.Matrix02 = $red * $contrast
$color.Matrix10 = $color.Matrix12 = $green * $contrast
$color.Matrix11 = ($green + $saturation) * $contrast
$color.Matrix20 = $color.Matrix21 = $blue * $contrast
$color.Matrix22 = ($blue + $saturation) * $contrast
$color.Matrix40 = $color.Matrix41 = $color.Matrix42 = .02 + (1 - $contrast) / 2
$attributes = [Drawing.Imaging.ImageAttributes]::new()
$attributes.SetColorMatrix($color)
$attributes.SetWrapMode([Drawing.Drawing2D.WrapMode]::TileFlipXY)
$encode = [Drawing.Imaging.EncoderParameters]::new(1)
$encode.Param[0] = [Drawing.Imaging.EncoderParameter]::new([Drawing.Imaging.Encoder]::Quality, [long]91)

try {
    foreach ($id in $ids) {
        $creditIndex = 0
        while ($creditIndex -lt $credits.Count -and $credits[$creditIndex] -notmatch "^- $id\.jpg:") { $creditIndex++ }
        if ($creditIndex + 1 -ge $credits.Count -or $credits[$creditIndex + 1] -notmatch '^\s*https://commons\.wikimedia\.org/wiki/File:(.+)$') {
            throw "Crédit Wikimedia introuvable pour $id.jpg."
        }
        $title = [uri]::UnescapeDataString($Matches[1].Trim())
        $raw = Join-Path $OriginalDirectory "$id.jpg"
        if (-not (Test-Path -LiteralPath $raw -PathType Leaf)) {
            # Wikimedia uses the first digits of the filename hash in its original upload path.
            $hash = [Convert]::ToHexString([Security.Cryptography.MD5]::HashData([Text.Encoding]::UTF8.GetBytes($title))).ToLowerInvariant()
            $url = 'https://upload.wikimedia.org/wikipedia/commons/' + $hash.Substring(0, 1) + '/' + $hash.Substring(0, 2) + '/' + [uri]::EscapeDataString($title)
            try {
                Invoke-WebRequest -Uri $url -UserAgent 'FireFrame-Paysages/1.0 (Wikimedia Commons photo preparation)' -OutFile "$raw.part" -TimeoutSec 60
                Move-Item -LiteralPath "$raw.part" -Destination $raw
            } catch {
                throw "Téléchargement de $id.jpg interrompu. Les originaux déjà reçus seront réutilisés. $($_.Exception.Message)"
            }
        }

        $source = [Drawing.Image]::FromFile($raw, $true)
        $result = $null
        $graphics = $null
        try {
            if ($source.PropertyIdList -contains 0x0112) {
                $orientation = [BitConverter]::ToUInt16($source.GetPropertyItem(0x0112).Value, 0)
                $rotations = @('RotateNoneFlipNone', 'RotateNoneFlipX', 'Rotate180FlipNone', 'Rotate180FlipX',
                    'Rotate90FlipX', 'Rotate90FlipNone', 'Rotate270FlipX', 'Rotate270FlipNone')
                if ($orientation -ge 1 -and $orientation -le 8) { $source.RotateFlip([Drawing.RotateFlipType]$rotations[$orientation - 1]) }
            }
            if ($source.Width -lt $width -or $source.Height -lt $height) {
                throw "L’original $id.jpg ne permet pas un recadrage 4K."
            }
            $scale = [Math]::Min($source.Width / $width, $source.Height / $height)
            $cropWidth = [single]($width * $scale)
            $cropHeight = [single]($height * $scale)
            $cropX = [single](($source.Width - $cropWidth) / 2)
            $cropY = [single](($source.Height - $cropHeight) / 2)
            $result = [Drawing.Bitmap]::new($width, $height, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
            $graphics = [Drawing.Graphics]::FromImage($result)
            $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $target = [Drawing.Rectangle]::new(0, 0, $width, $height)
            $graphics.DrawImage($source, $target, $cropX, $cropY, $cropWidth, $cropHeight, [Drawing.GraphicsUnit]::Pixel, $attributes)
            $file = Join-Path $OutputDirectory "$id.jpg"
            $result.Save($file, $jpeg, $encode)
            [pscustomobject]@{ File = $file; Original = "$($source.Width)×$($source.Height)"; Output = "${width}×${height}" }
        } finally {
            if ($null -ne $graphics) { $graphics.Dispose() }
            if ($null -ne $result) { $result.Dispose() }
            $source.Dispose()
        }
    }
} finally {
    $encode.Dispose()
    $attributes.Dispose()
}
