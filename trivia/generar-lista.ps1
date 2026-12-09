# Genera fotos\fotos.js a partir de la carpeta "fotos" y (opcional) fotos\titulos.txt
# Formato de cada linea de titulos.txt:   foto1.jpg [+ foto2.jpg] | titulo | pregunta (opcional)
$limit = 20   # cuantas fotos se usan por partida (las que tienen titulo siempre entran; el resto se sortea)
$dir = Join-Path $PSScriptRoot 'fotos'
$files = Get-ChildItem -LiteralPath $dir -File |
  Where-Object { $_.Extension -match '^\.(jpe?g|png|webp|gif|mp4|webm)$' } | Sort-Object Name
$items = New-Object System.Collections.ArrayList
$used = @{}
$t = Join-Path $dir 'titulos.txt'
if (Test-Path -LiteralPath $t) {
  foreach ($line in (Get-Content -LiteralPath $t -Encoding UTF8)) {
    $line = $line.Trim()
    if (-not $line -or $line.StartsWith('#')) { continue }
    $parts = $line -split '\|'
    $names = @(($parts[0] -split '\+') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $title = ''; if ($parts.Count -gt 1) { $title = $parts[1].Trim() }
    $q = ''; if ($parts.Count -gt 2) { $q = $parts[2].Trim() }
    foreach ($n in $names) { $used[$n] = 1 }
    [void]$items.Add([ordered]@{ files = [string[]]($names | ForEach-Object { "fotos/$_" }); title = $title; q = $q })
  }
}
foreach ($f in $files) {
  if (-not $used.ContainsKey($f.Name)) {
    [void]$items.Add([ordered]@{ files = [string[]]@("fotos/" + $f.Name); title = ''; q = '' })
  }
}
$lines = foreach ($it in $items) { '  ' + (ConvertTo-Json -Compress -InputObject $it) }
$text = "window.PHOTO_LIMIT = $limit;`nwindow.PHOTOS = [`n" + ($lines -join ",`n") + "`n];`n"
[System.IO.File]::WriteAllText((Join-Path $dir 'fotos.js'), $text, (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("Listo: " + $items.Count + " diapositivas de recuerdos en fotos\fotos.js")
