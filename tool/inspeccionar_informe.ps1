$ruta = (Join-Path $PSScriptRoot '..\informe.txt')
$item = Get-Item $ruta
Write-Host "Nombre: $($item.Name)"
Write-Host "Tamano: $($item.Length) bytes"
$bytes = [System.IO.File]::ReadAllBytes($ruta)
Write-Host "Primeros 20 bytes:"
$bytes[0..19] | ForEach-Object { Write-Host ('0x{0:X2}' -f $_) }