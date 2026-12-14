Get-ChildItem -Path (Split-Path $PSScriptRoot -Parent) -Recurse -Include *.tex,*.txt -File | ForEach-Object {
    if ($_.Length -gt 0) {
        Write-Host "$($_.Length) bytes - $($_.FullName)"
    }
}