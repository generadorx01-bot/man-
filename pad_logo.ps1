
Add-Type -AssemblyName System.Drawing

$sourcePath = "C:\Users\benit\.gemini\antigravity\scratch\mana\mobile_app\assets\app_logo.png"
$destPath = "C:\Users\benit\.gemini\antigravity\scratch\mana\mobile_app\assets\app_logo_padded.png"

# Load original image
$image = [System.Drawing.Image]::FromFile($sourcePath)

# Dimensions
$width = $image.Width
$height = $image.Height

# Create new bitmap (same size, compatible with transparent background)
$bmp = New-Object System.Drawing.Bitmap $width, $height
$graph = [System.Drawing.Graphics]::FromImage($bmp)

# Set high quality interpolation
$graph.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$graph.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$graph.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

# Clear with transparent background
$graph.Clear([System.Drawing.Color]::Transparent)

# Calculate new size (e.g. 70% of original)
$scale = 0.70
$newWidth = $width * $scale
$newHeight = $height * $scale

# Calculate position to center
$x = ($width - $newWidth) / 2
$y = ($height - $newHeight) / 2

# Draw the image scaled down and centered
$graph.DrawImage($image, $x, $y, $newWidth, $newHeight)

# Save result
$bmp.Save($destPath, [System.Drawing.Imaging.ImageFormat]::Png)

# Cleanup
$graph.Dispose()
$bmp.Dispose()
$image.Dispose()

Write-Host "Created app_logo_padded.png"
