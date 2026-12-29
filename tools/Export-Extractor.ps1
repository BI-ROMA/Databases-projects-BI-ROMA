<#
Escribe los archivos de un extractor de Pretoria (prt_<proveedor>, en la base Extractors) como los de Roma:
un juego por zona de venta, en <OutputPath>\<PROVEEDOR>\<yyyymmdd>\<sede>\. Solo lee la base; no cambia nada.
La carpeta del proveedor es el esquema sin el prefijo prt_, en mayusculas (prt_alicorp -> ALICORP).
La carpeta lleva el nombre de la sede, no su codigo (DimTerritories.TerritoryName: CHICLAYO, CHICLAYO PROVINCIAS).
Sirve mientras no exista el paquete SSIS de Pretoria.

  .\tools\Export-Extractor.ps1 -Schema prt_alicorp
  .\tools\Export-Extractor.ps1 -Schema prt_alicorp -Zones CHI-CEN, 'JAEN PROVINCIAS' -OutputPath D:\Envios   # codigo o nombre

Cada juego (como el de Roma, p. ej. el de Ica):
  - Ventas: solo las de la zona (COD_ZONA_SO).
  - Stock y compras: los del almacen de la sede de la zona (COD_ALMACEN_DIST, REFERENCIA_EXT). Las dos zonas
    de una sede (centro y provincias) llevan el mismo stock, como Ica y Nazca en Roma.
  - Maestros (clientes, productos, vendedores, rutas, mesas, zonas, dias de visita, supervisores, jefes): completos.
Las zonas son las activas de DimTerritories, con el almacen de su sede (DimBranches.IdWarehouse), leidas por el
servidor vinculado (-Source). Una zona sin venta lleva VENTA_SO solo con la fila de titulos.

Formato (el de los archivos de Roma): UTF-8 sin BOM, separador ';', sin comillas, fin de linea CRLF (tambien en
la ultima), la fila de titulos primero y NULL como vacio. Se detiene, sin escribir nada, si un valor trae ';' o
un salto de linea (el archivo saldria descuadrado) o si las tablas no son de la misma carga (FECHA_ENVIO).

Al final lee de vuelta cada archivo (BOM, CRLF, titulos, campos por linea, filas) y comprueba que toda la venta,
el stock y las compras salgan en algun juego. Sale con codigo 0 si todo cuadra y 1 si no.

Conexion: -Server/-Database con login SQL (-Credential; por defecto el de $env:USERPROFILE\extractors-sql.cred).
#>
param(
    [Parameter(Mandatory)][ValidatePattern('^\w+$')][string]$Schema,
    [string]$OutputPath = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Extractores'),
    [ValidatePattern('^[\w -]+$')][string[]]$Zones,
    [ValidatePattern('^\w+\.\w+$')][string]$Source = 'BI.Datamart_Pretoria',
    [string]$Server = '192.168.2.53',
    [string]$Database = 'Extractors',
    [System.Management.Automation.PSCredential]$Credential
)
$ErrorActionPreference = 'Stop'
if (-not (Get-Module RbiTools)) { Import-Module (Join-Path $PSScriptRoot 'RbiTools.psm1') }

# Archivo de cada tabla (los nombres de Roma) y la columna que reparte por zona o por almacen.
# Las tablas sin Zone ni Warehouse van completas en cada juego.
$Layouts = @{
    prt_alicorp = [ordered]@{
        Extractor_Customers   = @{ File = 'CLIENTE_SO' }
        Extractor_Purchase    = @{ File = 'COMPRAS_SI'; Warehouse = 'REFERENCIA_EXT' }
        Extractor_VisitDay    = @{ File = 'DIAVISITA_SO' }
        Extractor_Stock       = @{ File = 'INVENTARIO'; Warehouse = 'COD_ALMACEN_DIST' }
        Extractor_Managers    = @{ File = 'JEFEVENTA_SO' }
        Extractor_Products    = @{ File = 'MATERIAL' }
        Extractor_Teams       = @{ File = 'MESA_SO' }
        Extractor_Portfolios  = @{ File = 'RUTA_SO' }
        Extractor_Supervisors = @{ File = 'SUPERVISOR_SO' }
        Extractor_Sellers     = @{ File = 'VENDEDOR_SO' }
        Extractor_Sale        = @{ File = 'VENTA_SO'; Zone = 'COD_ZONA_SO' }
        Extractor_Zones       = @{ File = 'ZONA_SO' }
    }
    # Romex: el mismo formato y nombres que Alicorp, sin compras ni jefes de venta (no tiene esas tablas)
    prt_romex = [ordered]@{
        Extractor_Customers   = @{ File = 'CLIENTE_SO' }
        Extractor_VisitDay    = @{ File = 'DIAVISITA_SO' }
        Extractor_Stock       = @{ File = 'INVENTARIO'; Warehouse = 'COD_ALMACEN_DIST' }
        Extractor_Products    = @{ File = 'MATERIAL' }
        Extractor_Teams       = @{ File = 'MESA_SO' }
        Extractor_Portfolios  = @{ File = 'RUTA_SO' }
        Extractor_Supervisors = @{ File = 'SUPERVISOR_SO' }
        Extractor_Sellers     = @{ File = 'VENDEDOR_SO' }
        Extractor_Sale        = @{ File = 'VENTA_SO'; Zone = 'COD_ZONA_SO' }
        Extractor_Zones       = @{ File = 'ZONA_SO' }
    }
}
$layout = $Layouts[$Schema]
if (-not $layout) { throw "No hay nombres de archivo para el esquema $Schema; agregalo en `$Layouts." }

if (-not $Credential) {
    $credPath = Join-Path $env:USERPROFILE 'extractors-sql.cred'
    if (Test-Path $credPath) { $Credential = Import-Clixml $credPath }
}
$cn = New-RbiConnection -Server $Server -Database $Database -AppName 'Export-Extractor' -Credential $Credential
$cn.Open()
try {
    function Get-T([string]$Sql) { Get-SqlTable -Sql $Sql -Connection $cn }

    # Las tablas del esquema tienen que ser las del layout: una tabla nueva sin archivo no se pierde en silencio
    $tables = @((Get-T "SELECT name FROM sys.tables WHERE SCHEMA_NAME(schema_id) = '$Schema' AND name LIKE 'Extractor[_]%'").Rows | ForEach-Object { $_.name })
    $missing = @($layout.Keys | Where-Object { $_ -notin $tables })
    $extra = @($tables | Where-Object { $_ -notin $layout.Keys })
    if ($missing -or $extra) { throw "Las tablas de $Schema no son las del layout. Faltan: $($missing -join ', '). Sin archivo: $($extra -join ', ')." }

    # Zonas activas con el almacen de su sede
    $zoneTable = Get-T @"
SELECT t.TerritoryCode AS ZoneCode, t.TerritoryName AS ZoneName, w.WarehouseCode
FROM $Source.dbo.DimTerritories t
JOIN $Source.dbo.DimBranches b ON b.IdBranch = t.IdBranch
JOIN $Source.dbo.DimWarehouses w ON w.IdWarehouse = b.IdWarehouse
WHERE t.IdTerritory > 0 AND t.IsActive = 'A'
ORDER BY t.TerritoryCode
"@
    # Carpeta = nombre de la sede, sin los caracteres que Windows no acepta en un nombre de carpeta
    $invalid = [System.IO.Path]::GetInvalidFileNameChars()
    $allZones = @($zoneTable.Rows | ForEach-Object {
        $folder = ([string]$_.ZoneName).Trim()
        foreach ($c in $invalid) { $folder = $folder.Replace([string]$c, '_') }
        [pscustomobject]@{ Code = [string]$_.ZoneCode; Name = [string]$_.ZoneName; Folder = $folder; Warehouse = [string]$_.WarehouseCode }
    })
    $dup = @($allZones | Group-Object Folder | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
    if ($dup) { throw "Dos zonas con el mismo nombre de sede (irian a la misma carpeta): $($dup -join ', ')." }
    if ($Zones) {
        $unknown = @($Zones | Where-Object { $_ -notin $allZones.Code -and $_ -notin $allZones.Name })
        if ($unknown) { throw "Zonas que no estan activas en $Source.dbo.DimTerritories: $($unknown -join ', ')." }
        $runZones = @($allZones | Where-Object { $_.Code -in $Zones -or $_.Name -in $Zones })
    } else { $runZones = $allZones }

    # Cada tabla se lee una vez y cada fila se arma una vez como linea del archivo
    $data = @{}
    $sendDates = @{}
    foreach ($tName in $layout.Keys) {
        $t = Get-T "SELECT * FROM [$Schema].[$tName]"
        $nCols = $t.Columns.Count
        $keyCol = $layout[$tName].Warehouse
        if ($layout[$tName].Zone) { $keyCol = $layout[$tName].Zone }
        $header = $null
        $rows = New-Object System.Collections.Generic.List[object]
        foreach ($r in $t.Rows) {
            $line = [string]::Join(';', $r.ItemArray)   # DBNull se escribe vacio
            if ($line.Split(';').Length -ne $nCols -or $line.IndexOfAny([char[]]"`r`n") -ge 0) {
                throw "$tName trae un valor con ';' o con salto de linea: $line"
            }
            if ([string]$r['FECHA_ENVIO'] -eq 'FECHA_ENVIO') {
                if ($header) { throw "$tName tiene mas de una fila de titulos." }
                $header = $line
                continue
            }
            $sendDates[[string]$r['FECHA_ENVIO']] = $true
            $key = $null
            if ($keyCol) { $key = [string]$r[$keyCol] }
            $rows.Add([pscustomobject]@{ Key = $key; Line = $line })
        }
        if (-not $header) { throw "$tName no tiene la fila de titulos." }
        $data[$tName] = [pscustomobject]@{ Header = $header; Columns = $nCols; KeyCol = $keyCol; Rows = $rows }
    }
} finally { $cn.Close() }

if ($sendDates.Count -gt 1) { throw "Las tablas no son de la misma carga: FECHA_ENVIO $($sendDates.Keys -join ', '). Espera a que termine sp_Extractor_All." }
$sendDate = if ($sendDates.Count -eq 1) { [datetime]::ParseExact(@($sendDates.Keys)[0], 'dd/MM/yyyy', $null) } else { Get-Date }
$supplierFolder = ($Schema -replace '^prt_', '').ToUpper()
$baseDir = Join-Path (Join-Path $OutputPath $supplierFolder) $sendDate.ToString('yyyyMMdd')

# Escribir un juego por zona
$enc = New-Object System.Text.UTF8Encoding($false)
$written = New-Object System.Collections.Generic.List[object]
foreach ($z in $runZones) {
    $dir = Join-Path $baseDir $z.Folder
    [void](New-Item -ItemType Directory -Force $dir)
    foreach ($tName in $layout.Keys) {
        $d = $data[$tName]
        $l = $layout[$tName]
        # Sin "if" como expresion: dentro de un bucle, PowerShell 5.1 falla con "Argument types do not match"
        $lines = $d.Rows
        if ($l.Zone) { $lines = @($d.Rows | Where-Object { $_.Key -eq $z.Code }) }
        if ($l.Warehouse) { $lines = @($d.Rows | Where-Object { $_.Key -eq $z.Warehouse }) }
        $path = Join-Path $dir ($l.File + '.txt')
        $w = New-Object System.IO.StreamWriter($path, $false, $enc)
        $w.NewLine = "`r`n"
        try {
            $w.WriteLine($d.Header)
            foreach ($x in $lines) { $w.WriteLine($x.Line) }
        } finally { $w.Dispose() }
        $written.Add([pscustomobject]@{ Zone = $z.Code; Table = $tName; File = $l.File; Path = $path; Rows = $lines.Count; Header = $d.Header; Columns = $d.Columns })
    }
}

# Comprobar los archivos escritos, leyendolos de vuelta
$errors = New-Object System.Collections.Generic.List[string]
foreach ($f in $written) {
    $bytes = [System.IO.File]::ReadAllBytes($f.Path)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $errors.Add("$($f.Path): tiene BOM") }
    $text = $enc.GetString($bytes)
    if (-not $text.EndsWith("`r`n")) { $errors.Add("$($f.Path): la ultima linea no termina en CRLF") }
    if ($text.Replace("`r`n", '').IndexOfAny([char[]]"`r`n") -ge 0) { $errors.Add("$($f.Path): hay saltos de linea que no son CRLF") }
    $fileLines = $text.Substring(0, $text.Length - 2) -split "`r`n"
    if ($fileLines[0] -ne $f.Header) { $errors.Add("$($f.Path): la primera linea no es la fila de titulos") }
    if ($fileLines.Count -ne $f.Rows + 1) { $errors.Add("$($f.Path): $($fileLines.Count - 1) filas de datos, se esperaban $($f.Rows)") }
    $bad = @($fileLines | Where-Object { $_.Split(';').Length -ne $f.Columns }).Count
    if ($bad) { $errors.Add("$($f.Path): $bad lineas sin $($f.Columns) campos") }
}
# Toda la venta, el stock y las compras tienen que salir en algun juego (solo si se escribieron todas las zonas)
if (-not $Zones) {
    foreach ($tName in $layout.Keys) {
        $d = $data[$tName]
        if (-not $d.KeyCol) { continue }
        $keys = @($runZones.Warehouse)
        if ($layout[$tName].Zone) { $keys = @($runZones.Code) }
        $lost = @($d.Rows | Where-Object { $_.Key -notin $keys } | Group-Object Key | ForEach-Object { "$($_.Name) ($($_.Count))" })
        if ($lost) { $errors.Add("$($layout[$tName].File): filas que no salen en ningun juego, por $($d.KeyCol): $($lost -join ', ')") }
    }
}

"Archivos en $baseDir (FECHA_ENVIO $($sendDate.ToString('dd/MM/yyyy'))). Filas de datos por juego, sin la de titulos:"
$matrix = foreach ($z in $runZones) {
    $o = [ordered]@{ Zona = $z.Code; Sede = $z.Folder; Almacen = $z.Warehouse }
    foreach ($f in @($written | Where-Object { $_.Zone -eq $z.Code })) { $o[$f.File] = $f.Rows }
    [pscustomobject]$o
}
# Con las columnas nombradas: sin -Property, Format-Table muestra solo las 10 primeras
$props = @('Zona', 'Sede', 'Almacen') + @($layout.Values | ForEach-Object { $_.File })
($matrix | Format-Table -Property $props -AutoSize | Out-String -Width 500).Trim()
''
if ($errors.Count) {
    "ERRORES ($($errors.Count)):"
    $errors | ForEach-Object { "  $_" }
    exit 1
}
"Todo cuadra: $($written.Count) archivos con el formato de Roma."
exit 0
