<#
Compara las tablas de un extractor de Pretoria (prt_<proveedor>) con las del mismo proveedor en Roma,
en la base Extractors. El envio a los proveedores es un paquete SSIS que se cae con cualquier diferencia:
las tablas de Pretoria tienen que ser iguales a las de Roma. Solo lee; no cambia nada.

  .\tools\Compare-Extractor.ps1 -Schema prt_alicorp -Reference Alicorp
  .\tools\Compare-Extractor.ps1 -Schema prt_alicorp -Reference Alicorp -Connection $cn   # dentro de un ensayo

Que compara (las tablas Extractor_* del esquema de referencia):
  - Que existan las mismas tablas en los dos esquemas.
  - Columnas: nombre (con mayusculas), orden, tipo, largo, precision, nulos y collation.
  - Fila de titulos (FECHA_ENVIO = 'FECHA_ENVIO'): una sola y con el mismo texto que Roma, columna por columna.
  - Formato de los datos (sin la fila de titulos), en las columnas que en Roma son siempre:
      numero          -> en Pretoria tambien; y si en Roma todos llevan los mismos decimales, los mismos.
      fecha dd/mm/yyyy -> en Pretoria tambien.
    Los codigos (COD_*), numeros de documento, DNI y telefonos son texto y no se comparan: en Pretoria
    son los de Goal. Una tabla sin datos en alguno de los dos esquemas no se compara en formato.
Sale con codigo 0 si todo esta igual y 1 si hay alguna diferencia.

Conexion: -Connection (una ya abierta, p. ej. la del ensayo) o -Server/-Database con login SQL
(-Credential; por defecto el de $env:USERPROFILE\extractors-sql.cred).
#>
param(
    [Parameter(Mandatory)][ValidatePattern('^\w+$')][string]$Schema,
    [Parameter(Mandatory)][ValidatePattern('^\w+$')][string]$Reference,
    [string]$Server = '192.168.2.53',
    [string]$Database = 'Extractors',
    [System.Management.Automation.PSCredential]$Credential,
    [System.Data.SqlClient.SqlConnection]$Connection,
    [string[]]$TextColumns = @('COD_*', 'NRO_*', 'NUMERO_*', 'SERIE_*', 'DNI_*', 'TELEFONO_*')
)
$ErrorActionPreference = 'Stop'
# Sin -Force si ya esta cargado: recargar el modulo borraria la conexion de quien llama (p. ej. un ensayo)
if (-not (Get-Module RbiTools)) { Import-Module (Join-Path $PSScriptRoot 'RbiTools.psm1') }

$own = $false
if (-not $Connection) {
    if (-not $Credential) {
        $credPath = Join-Path $env:USERPROFILE 'extractors-sql.cred'
        if (Test-Path $credPath) { $Credential = Import-Clixml $credPath }
    }
    $Connection = New-RbiConnection -Server $Server -Database $Database -AppName 'Compare-Extractor' -Credential $Credential
    $Connection.Open()
    $own = $true
}

$diffs = New-Object System.Collections.Generic.List[object]
function Add-Diff([string]$Table, [string]$Column, [string]$What, $RefValue, $Value) {
    $diffs.Add([pscustomobject]@{ Tabla = $Table; Columna = $Column; Que = $What; $Reference = [string]$RefValue; $Schema = [string]$Value })
}
function Get-T([string]$Sql) { Get-SqlTable -Sql $Sql -Connection $Connection }
function Test-Text([string]$Name) { foreach ($p in $TextColumns) { if ($Name -like $p) { return $true } }; $false }
function Format-Type($r) {
    # El tipo como se escribe en SQL: nvarchar(50), decimal(18,2)
    $len = if ([int]$r.Len -eq -1) { 'max' } elseif ($r.Ty -in 'nvarchar', 'nchar') { [int]$r.Len / 2 } else { [int]$r.Len }
    if ($r.Ty -in 'nvarchar', 'nchar', 'varchar', 'char', 'varbinary', 'binary') { return "$($r.Ty)($len)" }
    if ($r.Ty -in 'decimal', 'numeric') { return "$($r.Ty)($($r.Prec),$($r.Sc))" }
    $r.Ty
}

try {
    $cols = Get-T @"
SELECT s.name AS Sch, t.name AS Tbl, c.column_id AS Pos, c.name AS Col, ty.name AS Ty, c.max_length AS Len,
       c.precision AS Prec, c.scale AS Sc, c.is_nullable AS Nul, ISNULL(c.collation_name, '') AS Coll
FROM sys.columns c
JOIN sys.tables  t  ON t.object_id = c.object_id
JOIN sys.schemas s  ON s.schema_id = t.schema_id
JOIN sys.types   ty ON ty.user_type_id = c.user_type_id
WHERE s.name IN ('$Schema', '$Reference') AND t.name LIKE 'Extractor[_]%'
ORDER BY s.name, t.name, c.column_id
"@
    $ref = @{}; $tgt = @{}
    foreach ($r in $cols.Rows) {
        $h = if ($r.Sch -eq $Reference) { $ref } else { $tgt }
        if (-not $h.ContainsKey($r.Tbl)) { $h[$r.Tbl] = New-Object System.Collections.Generic.List[object] }
        $h[$r.Tbl].Add($r)
    }
    if ($ref.Count -eq 0) { throw "El esquema $Reference no tiene tablas Extractor_*." }

    foreach ($t in $tgt.Keys | Where-Object { -not $ref.ContainsKey($_) }) { Add-Diff $t '' "tabla solo en $Schema" '' 'existe' }

    $tablesOk = 0
    foreach ($t in $ref.Keys | Sort-Object) {
        if (-not $tgt.ContainsKey($t)) { Add-Diff $t '' "falta la tabla en $Schema" 'existe' ''; continue }
        $rc = $ref[$t]; $tc = $tgt[$t]; $before = $diffs.Count

        # Columnas, por posicion
        $n = [math]::Max($rc.Count, $tc.Count)
        for ($i = 0; $i -lt $n; $i++) {
            $a = if ($i -lt $rc.Count) { $rc[$i] } else { $null }
            $b = if ($i -lt $tc.Count) { $tc[$i] } else { $null }
            if (-not $a) { Add-Diff $t $b.Col "columna $($i + 1) sobra" '' $b.Col; continue }
            if (-not $b) { Add-Diff $t $a.Col "columna $($i + 1) falta" $a.Col ''; continue }
            if ($a.Col -cne $b.Col) { Add-Diff $t $a.Col "columna $($i + 1): nombre" $a.Col $b.Col; continue }
            $ta = Format-Type $a; $tb = Format-Type $b
            if ($ta -ne $tb) { Add-Diff $t $a.Col 'tipo o largo' $ta $tb }
            if ([bool]$a.Nul -ne [bool]$b.Nul) { Add-Diff $t $a.Col 'nulos' $(if ($a.Nul) { 'NULL' } else { 'NOT NULL' }) $(if ($b.Nul) { 'NULL' } else { 'NOT NULL' }) }
            if ($a.Coll -ne $b.Coll) { Add-Diff $t $a.Col 'collation' $a.Coll $b.Coll }
        }
        $sameNames = (($rc | ForEach-Object { $_.Col }) -join ',') -ceq (($tc | ForEach-Object { $_.Col }) -join ',')
        if (-not $sameNames) { continue }   # sin las mismas columnas no se pueden comparar titulos ni formatos

        # Fila de titulos
        $hr = Get-T "SELECT * FROM [$Reference].[$t] WHERE FECHA_ENVIO = 'FECHA_ENVIO'"
        $ht = Get-T "SELECT * FROM [$Schema].[$t] WHERE FECHA_ENVIO = 'FECHA_ENVIO'"
        if ($ht.Rows.Count -ne 1) { Add-Diff $t 'FECHA_ENVIO' 'filas de titulos' $hr.Rows.Count $ht.Rows.Count }
        if ($hr.Rows.Count -ge 1 -and $ht.Rows.Count -ge 1) {
            foreach ($c in $rc) {
                $va = [string]$hr.Rows[0][$c.Col]; $vb = [string]$ht.Rows[0][$c.Col]
                if ($va -cne $vb) { Add-Diff $t $c.Col 'texto del titulo' $va $vb }
            }
        }

        # Formato de los datos: una lectura por tabla y esquema
        $fc = @($rc | Where-Object { -not (Test-Text $_.Col) })
        $agg = for ($i = 0; $i -lt $fc.Count; $i++) {
            $c = "[$($fc[$i].Col)]"
            $num = "TRY_CONVERT(decimal(38, 10), $c) IS NOT NULL"
            $dec = "IIF(CHARINDEX('.', $c) > 0, LEN($c) - CHARINDEX('.', $c), 0)"
            "SUM(IIF($num, 1, 0)) AS n$i, SUM(IIF($c LIKE '[0-3][0-9]/[01][0-9]/[12][0-9][0-9][0-9]', 1, 0)) AS d$i, " +
            "MIN(CASE WHEN $num THEN $dec ELSE 99 END) AS mn$i, MAX(CASE WHEN $num THEN $dec ELSE -1 END) AS mx$i"
        }
        $q = "SELECT COUNT(*) AS Rows, $($agg -join ', ') FROM [{0}].[$t] WHERE ISNULL(FECHA_ENVIO, '') <> 'FECHA_ENVIO'"
        $fr = (Get-T ($q -f $Reference)).Rows[0]; $ft = (Get-T ($q -f $Schema)).Rows[0]
        if ([int]$fr.Rows -gt 0 -and [int]$ft.Rows -gt 0) {
            for ($i = 0; $i -lt $fc.Count; $i++) {
                $col = $fc[$i].Col
                if ([int]$fr["n$i"] -eq [int]$fr.Rows) {
                    if ([int]$ft["n$i"] -ne [int]$ft.Rows) { Add-Diff $t $col 'numero: filas que no son numero' 0 ([int]$ft.Rows - [int]$ft["n$i"]) }
                    elseif ([int]$fr["mn$i"] -eq [int]$fr["mx$i"] -and ([int]$ft["mn$i"] -ne [int]$fr["mn$i"] -or [int]$ft["mx$i"] -ne [int]$fr["mx$i"])) {
                        Add-Diff $t $col 'numero: decimales' $fr["mn$i"] "$($ft["mn$i"]) a $($ft["mx$i"])"
                    }
                }
                elseif ([int]$fr["d$i"] -eq [int]$fr.Rows -and [int]$ft["d$i"] -ne [int]$ft.Rows) {
                    Add-Diff $t $col 'fecha dd/mm/yyyy: filas con otro formato' 0 ([int]$ft.Rows - [int]$ft["d$i"])
                }
            }
        }
        if ($diffs.Count -eq $before) { $tablesOk++ }
    }
}
finally { if ($own) { $Connection.Close() } }

"Esquema $Schema contra $Reference ($($ref.Count) tablas de referencia): $tablesOk iguales."
if ($diffs.Count -eq 0) { 'Todo igual.'; exit 0 }
'Diferencias:'
($diffs | Format-Table -AutoSize -Wrap | Out-String -Width 300).Trim()
exit 1
