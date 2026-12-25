param(
  [Parameter(Mandatory = $true)][string]$ZipPath,
  [Parameter(Mandatory = $true)][string]$Destination
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$resolvedZip = (Resolve-Path -LiteralPath $ZipPath).Path
$fullDest = [System.IO.Path]::GetFullPath($Destination)
New-Item -ItemType Directory -Force -Path $fullDest | Out-Null

# Only extract the two executables we need. Archive paths are never used as
# output paths, so a crafted ZIP cannot write elsewhere or unpack arbitrary files.
# Keep this file ASCII-only for Windows PowerShell 5.1 UTF-8 handling.
$zip = [System.IO.Compression.ZipFile]::OpenRead($resolvedZip)
try {
  foreach ($file in @('ffmpeg.exe', 'ffprobe.exe')) {
    $matches = @($zip.Entries | Where-Object {
      $normalized = $_.FullName -replace '\\', '/'
      $_.Name -ieq $file -and ($normalized -ieq $file -or $normalized -match ('(^|/)bin/' + [regex]::Escape($file) + '$'))
    })
    if ($matches.Count -eq 0) {
      throw "ENGINE_ZIP_MISSING_ENTRY: $file (expected bin/$file or $file at archive root)"
    }
    $entry = $matches | Sort-Object Length -Descending | Select-Object -First 1
    if ($entry.Length -le 0 -or $entry.Length -gt 600MB) {
      throw "ENGINE_ZIP_ENTRY_TOO_LARGE: $file"
    }
    $target = Join-Path $fullDest $file
    $input = $entry.Open()
    try {
      $output = [System.IO.File]::Open($target, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
      try { $input.CopyTo($output) } finally { $output.Dispose() }
    } finally {
      $input.Dispose()
    }
  }
} finally {
  $zip.Dispose()
}
