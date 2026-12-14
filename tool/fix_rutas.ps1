$p='app-residuos-web/src/App.tsx'
$c=[IO.File]::ReadAllText($p)
$c=[regex]::Replace($c,'<RootPlaceholderPage\s+titulo="Municipalidades"[\s\S]*?/>','<MunicipalidadesPage />')
$c=[regex]::Replace($c,'<RootPlaceholderPage\s+titulo="Administradores"[\s\S]*?/>','<AdministradoresPage />')
$c=$c.Replace("import RootPlaceholderPage from './pages/root/RootPlaceholderPage';`r`n",'')
[IO.File]::WriteAllText($p,$c)
Write-Output 'OK'