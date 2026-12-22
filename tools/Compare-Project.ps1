<#
Compara los proyectos con lo publicado en el servidor: dice que objetos estan iguales,
distintos, sin publicar o solo en el servidor. Solo lee; no cambia nada.

  .\tools\Compare-Project.ps1                                  # DW_PRT y Datamart_Pretoria en RBI
  .\tools\Compare-Project.ps1 -Projects Datamart_Pretoria
  .\tools\Compare-Project.ps1 -Projects 'Carpeta=BaseDeDatos'  # si la base no se llama como la carpeta
  .\tools\Compare-Project.ps1 -Projects Extractors -Server 192.168.2.53 -Credential (Import-Clixml "$env:USERPROFILE\extractors-sql.cred")
                                                               # servidor fuera del dominio: login SQL

Que compara:
  - Procedimientos, triggers, funciones y vistas: el texto del archivo contra OBJECT_DEFINITION,
    sin contar espacios al inicio y fin de linea ni la diferencia entre CREATE y CREATE OR ALTER.
  - Tablas: columnas, orden de columnas, tipo, largo, precision, nulos e identidad. No compara
    restricciones, indices ni valores por defecto.
  - Objetos de usuario que estan en el servidor y no en el proyecto (SOLO EN SERVIDOR).
Se saltan las carpetas bin, obj, Jobs y Security (no se publican con el proyecto).

Sale con codigo 0 si todo esta igual y 1 si hay alguna diferencia.
#>
param(
    [string[]]$Projects = @('DW_PRT', 'Datamart_Pretoria'),
    [string]$Server = 'RBI',
    [System.Management.Automation.PSCredential]$Credential   # sin esto: autenticacion de Windows
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $PSScriptRoot 'RbiTools.psm1') -Force

function Get-Norm([string]$s) {
    if ($null -eq $s) { return $null }
    $s = [regex]::Replace($s, '(?i)\bCREATE\s+OR\s+ALTER\s+(PROCEDURE|TRIGGER|FUNCTION|VIEW)\b', 'CREATE $1')
    $lines = ($s -replace "`r", '') -split "`n" | ForEach-Object { [regex]::Replace($_.Trim(), '[ \t]+', ' ') }
    (($lines -join "`n").Trim())
}
function Get-Table([System.Data.SqlClient.SqlConnection]$cn, [string]$sql, [hashtable]$params = @{}) {
    $c = $cn.CreateCommand(); $c.CommandText = $sql
    foreach ($k in $params.Keys) { [void]$c.Parameters.AddWithValue($k, $params[$k]) }
    $t = New-Object System.Data.DataTable; $t.Load($c.ExecuteReader()); , $t
}

$results = New-Object System.Collections.Generic.List[object]
foreach ($item in $Projects) {
    $folder, $db = $item -split '=', 2
    if (-not $db) { $db = $folder }
    $dir = Join-Path $root $folder
    if (-not (Test-Path $dir)) { throw "No existe la carpeta $dir" }

    $cn = New-RbiConnection -Server $Server -Database $db -AppName 'Compare-Project' -Credential $Credential
    $cn.Open()
    try {
        $files = Get-ChildItem $dir -Recurse -Filter *.sql | Where-Object { $_.FullName.Substring($dir.Length) -notmatch '\\(bin|obj|Jobs|Security)\\' }
        foreach ($f in $files) {
            $rel = $f.FullName.Substring($root.Length + 1)
            $txt = [IO.File]::ReadAllText($f.FullName)
            foreach ($b in [regex]::Split($txt, '(?im)^\s*GO\s*$')) {
                $body = $b.Trim()
                if (-not $body) { continue }
                $m = [regex]::Match($body, '(?is)^(?:/\*.*?\*/\s*)?CREATE\s+(?:OR\s+ALTER\s+)?(PROCEDURE|TRIGGER|FUNCTION|VIEW|TABLE)\s+\[?(\w+)\]?\.\[?(\w+)\]?')
                if (-not $m.Success) { continue }
                $kind = $m.Groups[1].Value.ToUpper()
                $obj = "$($m.Groups[2].Value).$($m.Groups[3].Value)"

                if ($kind -eq 'TABLE') {
                    $t = Get-Table $cn "SELECT c.name, t.name tipo, c.max_length, c.precision, c.scale, c.is_nullable, c.is_identity FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id WHERE c.object_id = OBJECT_ID(@o) ORDER BY c.column_id" @{ '@o' = $obj }
                    if ($t.Rows.Count -eq 0) { $results.Add([pscustomobject]@{ Base = $db; Objeto = $obj; Tipo = 'TABLE'; Estado = 'NO EXISTE EN SERVIDOR'; Detalle = $rel }); continue }
                    $diffs = @()
                    $fileCols = @{}
                    $fileOrder = @()
                    foreach ($line in ($body -split "`r?`n")) {
                        $cm = [regex]::Match($line, '^\s*\[(?<n>[^\]]+)\]\s+\[?(?<t>[A-Za-z0-9]+)\]?\s*(?:\((?<a>[^)]*)\))?(?<r>.*)$')
                        if (-not $cm.Success) { continue }
                        $n = $cm.Groups['n'].Value; $ty = $cm.Groups['t'].Value.ToLower(); $a = $cm.Groups['a'].Value -replace '\s', ''; $r = $cm.Groups['r'].Value
                        $fileCols[$n.ToLower()] = $true
                        $fileOrder += $n.ToLower()
                        if ($ty -eq 'as') { continue }   # columna calculada
                        $row = $t.Select("name = '$($n.Replace("'", "''"))'")
                        if ($row.Count -eq 0) { $diffs += "falta columna $n en el servidor"; continue }
                        $row = $row[0]
                        $dbTy = $row.tipo.ToLower(); if ($dbTy -eq 'numeric') { $dbTy = 'decimal' }; if ($ty -eq 'numeric') { $ty = 'decimal' }
                        if ($dbTy -ne $ty) { $diffs += "$n tipo $ty vs servidor $dbTy" }
                        elseif ($ty -eq 'decimal' -and $a) {
                            $ps = $a -split ','
                            if ([int]$ps[0] -ne [int]$row.precision -or [int]$ps[1] -ne [int]$row.scale) { $diffs += "$n decimal($a) vs servidor ($($row.precision),$($row.scale))" }
                        }
                        elseif ($ty -match 'char|binary' -and $a) {
                            $len = if ($a -ieq 'MAX') { -1 } elseif ($ty -like 'n*') { 2 * [int]$a } else { [int]$a }
                            if ($len -ne [int]$row.max_length) { $diffs += "$n $ty($a) vs servidor max_length $($row.max_length)" }
                        }
                        $nullable = -not ($r -match '(?i)NOT\s+NULL')
                        if ($nullable -ne [bool]$row.is_nullable) { $diffs += "$n nulos: archivo $nullable vs servidor $([bool]$row.is_nullable)" }
                        if (($r -match '(?i)IDENTITY') -ne [bool]$row.is_identity) { $diffs += "$n identity distinto" }
                    }
                    foreach ($dr in $t.Rows) { if (-not $fileCols.ContainsKey($dr.name.ToLower())) { $diffs += "columna $($dr.name) sobra en el servidor" } }
                    if (-not $diffs) {   # mismas columnas: falta ver que esten en el mismo orden
                        $dbOrder = @($t.Rows | ForEach-Object { $_.name.ToLower() })
                        if (($fileOrder -join ',') -ne ($dbOrder -join ',')) { $diffs += "orden de columnas distinto (servidor: $($dbOrder -join ', '))" }
                    }
                    $results.Add([pscustomobject]@{ Base = $db; Objeto = $obj; Tipo = 'TABLE'; Estado = $(if ($diffs) { 'DISTINTO' } else { 'igual' }); Detalle = ($diffs -join '; ') })
                }
                else {
                    $t = Get-Table $cn 'SELECT OBJECT_DEFINITION(OBJECT_ID(@o)) d' @{ '@o' = $obj }
                    $def = $t.Rows[0].d; if ($def -is [DBNull]) { $def = $null }
                    $detail = ''
                    if ($null -eq $def) { $state = 'NO EXISTE EN SERVIDOR'; $detail = $rel }
                    elseif ((Get-Norm $def) -ceq (Get-Norm $body)) { $state = 'igual' }
                    else {
                        $state = 'DISTINTO'
                        $a1 = (Get-Norm $def) -split "`n"; $b1 = (Get-Norm $body) -split "`n"; $i = 0
                        while ($i -lt [Math]::Min($a1.Count, $b1.Count) -and $a1[$i] -ceq $b1[$i]) { $i++ }
                        $detail = "linea $($i + 1): servidor [$(if ($i -lt $a1.Count) { $a1[$i] })] vs archivo [$(if ($i -lt $b1.Count) { $b1[$i] })]"
                    }
                    $results.Add([pscustomobject]@{ Base = $db; Objeto = $obj; Tipo = $kind; Estado = $state; Detalle = $detail })
                }
            }
        }
        # Objetos de usuario en el servidor que no estan en el proyecto
        $t = Get-Table $cn "SELECT SCHEMA_NAME(schema_id) + '.' + name o, type_desc FROM sys.objects WHERE type IN ('U', 'P', 'TR', 'FN', 'IF', 'TF', 'V') AND is_ms_shipped = 0 ORDER BY 1"
        $inProj = @{}
        foreach ($r in $results | Where-Object { $_.Base -eq $db }) { $inProj[$r.Objeto.ToLower()] = $true }
        foreach ($r in $t.Rows) { if (-not $inProj.ContainsKey($r.o.ToLower())) { $results.Add([pscustomobject]@{ Base = $db; Objeto = $r.o; Tipo = $r.type_desc; Estado = 'SOLO EN SERVIDOR'; Detalle = '' }) } }
    }
    finally { $cn.Close() }
}

"Servidor $Server"
"Resumen:"
$results | Group-Object Base, Tipo, Estado | Sort-Object Name | ForEach-Object { "  {0}: {1}" -f $_.Name, $_.Count }
$diff = @($results | Where-Object { $_.Estado -ne 'igual' })
""
if ($diff.Count -eq 0) { "Todo igual." ; exit 0 }
"Diferencias:"
($diff | Format-Table -AutoSize -Wrap | Out-String -Width 300).Trim()
exit 1
