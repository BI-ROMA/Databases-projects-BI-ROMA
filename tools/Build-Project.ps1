<#
Compila los proyectos en una copia fuera de OneDrive, para no llenar la carpeta
sincronizada con bin y obj. La copia se rehace cada vez (robocopy /MIR sin bin, obj ni .git).

  .\tools\Build-Project.ps1                          # Datamart_Pretoria (compila tambien DW_PRT)
  .\tools\Build-Project.ps1 -Projects DW_SR3, Datamart_Roma

Muestra los errores y el resumen de dotnet build. Sale con el codigo de dotnet
(0 si compilo). Las advertencias que ya existian no son errores.
#>
param(
    [string[]]$Projects = @('Datamart_Pretoria'),
    [string]$BuildDir = (Join-Path $env:TEMP 'dbprojects-build')
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

$folders = Get-ChildItem $root -Directory | Where-Object { Test-Path (Join-Path $_.FullName "$($_.Name).sqlproj") }
foreach ($f in $folders) {
    & robocopy $f.FullName (Join-Path $BuildDir $f.Name) /MIR /XD bin obj .git /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy fallo al copiar $($f.Name) (codigo $LASTEXITCODE)." }
}

$exit = 0
foreach ($p in $Projects) {
    $proj = Join-Path $BuildDir "$p\$p.sqlproj"
    if (-not (Test-Path $proj)) { throw "No existe $p\$p.sqlproj en el repositorio." }
    "== $p"
    $out = & dotnet build $proj -nologo 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $out | Where-Object { $_ -match ': error ' } | Sort-Object -Unique
    $out | Where-Object { $_ -match '^\s*(Build succeeded|Build FAILED|\d+ Warning\(s\)|\d+ Error\(s\))' } | ForEach-Object { $_.Trim() }
    if ($code -ne 0) { $exit = $code }
}
exit $exit
