$p='lib/screens/admin_municipal_screen.dart'
$c=[IO.File]::ReadAllText($p)
$key="_tarjetaModulo(`r`n                icono: Icons.people_rounded,"
$i=$c.IndexOf($key)
if($i -lt 0){Write-Output 'NO MATCH';exit 1}
$prev=$c.LastIndexOf("const SizedBox(height: 12),",$i)
if($prev -lt 0){Write-Output 'NO SIZED';exit 1}
$block="              const SizedBox(height: 12),`r`n              _tarjetaModulo(`r`n                icono: Icons.report_gmailerrorred_rounded,`r`n                titulo: 'Malos trabajos',`r`n                sub: 'Incidencias de recoleccion',`r`n                color: const Color(0xFFEF4444),`r`n                onTap: () => _navegarA(const MalosTrabajosScreen()),`r`n              ),`r`n"
$newC=$c.Substring(0,$prev)+$block+$c.Substring($i)
[IO.File]::WriteAllText($p,$newC)
Write-Output 'OK'