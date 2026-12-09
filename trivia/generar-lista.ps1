# Genera fotos\fotos.js a partir de la carpeta "fotos". El nombre de cada archivo es su titulo.
# (Opcional: fotos\titulos.txt para titulos escritos a mano)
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
# Fotos sin lista: el NOMBRE DEL ARCHIVO es el titulo. Si termina en numero (Italia 1, Italia 2) se juntan.
# Opcional: un numero al inicio ordena (01 - Italia 1.jpg). Nombres de camara (IMG_1234, FXRU9530) no tienen titulo.
$groups = [ordered]@{}
foreach ($f in $files) {
  if ($used.ContainsKey($f.Name)) { continue }
  $base = [System.IO.Path]::GetFileNameWithoutExtension($f.Name).Trim()
  $title = ''
  if ($base -notmatch '^(IMG|DSC|PXL|VID|MVIMG|WA|PHOTO|Screenshot)[_\-\s]?\d' -and
      $base -notmatch '^[A-Za-z]{1,6}[_-]?\d{3,}$' -and
      $base -notmatch '^[\d_\-\s]+$') {
    $tt = $base -replace '^\d{1,2}\s*[-_.]\s*', ''
    $tt = $tt -replace '[\s_-]*\d{1,2}$', ''
    $title = $tt.Trim()
  }
  if ($title) { $key = $title.ToLower() } else { $key = '__' + $f.Name }
  if (-not $groups.Contains($key)) {
    $groups[$key] = @{ title = $title; files = (New-Object System.Collections.ArrayList) }
  }
  [void]$groups[$key].files.Add("fotos/" + $f.Name)
}
foreach ($g in $groups.Values) {
  [void]$items.Add([ordered]@{ files = [string[]]@($g.files); title = $g.title; q = '' })
}
$lines = foreach ($it in $items) { '  ' + (ConvertTo-Json -Compress -InputObject $it) }
$text = "window.PHOTO_LIMIT = $limit;`nwindow.PHOTOS = [`n" + ($lines -join ",`n") + "`n];`n"
[System.IO.File]::WriteAllText((Join-Path $dir 'fotos.js'), $text, (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("Listo: " + $items.Count + " diapositivas de recuerdos en fotos\fotos.js")
