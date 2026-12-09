# Genera fotos\fotos.js con todas las fotos y videos de la carpeta "fotos"
$dir = Join-Path $PSScriptRoot 'fotos'
$files = Get-ChildItem -LiteralPath $dir -File |
  Where-Object { $_.Extension -match '^\.(jpe?g|png|webp|gif|mp4|webm)$' } |
  Sort-Object Name
$lines = foreach ($f in $files) {
  $name = $f.Name.Replace('\','/').Replace('"','\"')
  '  {"file":"fotos/' + $name + '"}'
}
$text = "window.PHOTOS = [`n" + ($lines -join ",`n") + "`n];`n"
[System.IO.File]::WriteAllText((Join-Path $dir 'fotos.js'), $text, (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("Listo: " + @($files).Count + " archivos agregados a fotos\fotos.js")
