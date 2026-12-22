<#
RbiTools: funciones para trabajar contra el servidor RBI desde PowerShell 5.1.

No hay sqlcmd ni sqlpackage en la maquina: todo va por System.Data.SqlClient con
autenticacion de Windows. Los archivos .sql se parten en lotes por las lineas GO.

Para un servidor fuera del dominio (Extractors, 192.168.2.53) se usa un login SQL con
-Credential. El usuario guarda la credencial una vez, cifrada con su usuario de Windows:
    Get-Credential | Export-Clixml "$env:USERPROFILE\extractors-sql.cred"
y los scripts la leen:
    Connect-Rbi -Server 192.168.2.53 -Database Extractors -Credential (Import-Clixml "$env:USERPROFILE\extractors-sql.cred")

Uso tipico en un script de despliegue:

    Import-Module "$PSScriptRoot\..\tools\RbiTools.psm1" -Force
    Connect-Rbi -Database Datamart_Pretoria -AppName 'Datamart_Pretoria cambio X'
    try {
        Wait-JobWindow -Jobs (Get-PretoriaJobs)
        Invoke-Sql 'BEGIN TRANSACTION;'
        try {
            Invoke-SqlFile "$root\Datamart_Pretoria\dbo\StoredProcedures\sp_X.sql"
            Show-Query 'Control' 'SELECT ...'
            if ($Mode -eq 'Real') { Invoke-Sql 'COMMIT TRANSACTION;' }
        }
        finally { Undo-OpenTransaction }
    }
    finally { Disconnect-Rbi }

Todas las funciones usan la conexion abierta por Connect-Rbi, salvo que se pase -Connection.
#>

$script:Cn = $null

function New-RbiConnection {
    <#
    Crea (sin abrir) una SqlConnection. Sin -Credential: autenticacion de Windows.
    Con -Credential: login SQL; la contrasena va como SqlCredential, nunca en el texto de conexion.
    Tambien la usa Compare-Project.ps1.
    #>
    param(
        [Parameter(Mandatory)][string]$Server,
        [Parameter(Mandatory)][string]$Database,
        [string]$AppName = 'RbiTools',
        [int]$ConnectTimeout = 8,
        [System.Management.Automation.PSCredential]$Credential
    )
    $base = "Server=$Server;Database=$Database;Connect Timeout=$ConnectTimeout;Application Name=$AppName"
    if (-not $Credential) {
        return New-Object System.Data.SqlClient.SqlConnection "$base;Integrated Security=SSPI"
    }
    $secret = $Credential.Password.Copy()
    $secret.MakeReadOnly()
    $cn = New-Object System.Data.SqlClient.SqlConnection $base
    $cn.Credential = New-Object System.Data.SqlClient.SqlCredential ($Credential.UserName.TrimStart('\'), $secret)
    $cn
}

function Connect-Rbi {
    <#
    Abre la conexion por defecto del modulo. Los mensajes PRINT y RAISERROR de nivel bajo
    se muestran con el prefijo "   | ". Con -PassThru devuelve la conexion.
    Sin -Credential usa autenticacion de Windows; con -Credential, un login SQL.
    #>
    param(
        [Parameter(Mandatory)][string]$Database,
        [string]$Server = 'RBI',
        [string]$AppName = 'RbiTools',
        [int]$ConnectTimeout = 8,
        [System.Management.Automation.PSCredential]$Credential,
        [switch]$PassThru
    )
    if ($script:Cn) { Disconnect-Rbi }
    $cn = New-RbiConnection -Server $Server -Database $Database -AppName $AppName -ConnectTimeout $ConnectTimeout -Credential $Credential
    $cn.add_InfoMessage({ param($s, $e) Write-Host ('   | ' + $e.Message) })
    $cn.Open()
    $script:Cn = $cn
    if ($PassThru) { $cn }
}

function Disconnect-Rbi {
    if ($script:Cn) { $script:Cn.Close(); $script:Cn = $null }
}

function Get-RbiConnection([System.Data.SqlClient.SqlConnection]$Connection) {
    if ($Connection) { return $Connection }
    if (-not $script:Cn) { throw 'No hay conexion abierta: llama primero a Connect-Rbi.' }
    $script:Cn
}

function New-RbiCommand([string]$Sql, [System.Data.SqlClient.SqlConnection]$Connection, [int]$Timeout) {
    $c = (Get-RbiConnection $Connection).CreateCommand()
    $c.CommandTimeout = $Timeout
    $c.CommandText = $Sql
    $c
}

function Invoke-Sql {
    <# Ejecuta un lote sin devolver filas. #>
    param([Parameter(Mandatory)][string]$Sql, [System.Data.SqlClient.SqlConnection]$Connection, [int]$Timeout = 900)
    [void](New-RbiCommand $Sql $Connection $Timeout).ExecuteNonQuery()
}

function Get-SqlValue {
    <# Devuelve la primera columna de la primera fila. #>
    param([Parameter(Mandatory)][string]$Sql, [System.Data.SqlClient.SqlConnection]$Connection, [int]$Timeout = 900)
    $v = (New-RbiCommand $Sql $Connection $Timeout).ExecuteScalar()
    if ($v -is [DBNull]) { $null } else { $v }
}

function Get-SqlTable {
    <# Devuelve un DataTable con el resultado. #>
    param([Parameter(Mandatory)][string]$Sql, [System.Data.SqlClient.SqlConnection]$Connection, [int]$Timeout = 900)
    $t = New-Object System.Data.DataTable
    $t.Load((New-RbiCommand $Sql $Connection $Timeout).ExecuteReader())
    , $t
}

function Show-Query {
    <# Imprime un titulo y el resultado de la consulta como tabla de texto. #>
    param([Parameter(Mandatory)][string]$Title, [Parameter(Mandatory)][string]$Sql, [System.Data.SqlClient.SqlConnection]$Connection, [int]$Timeout = 900)
    "### $Title"
    $t = Get-SqlTable -Sql $Sql -Connection $Connection -Timeout $Timeout
    ($t | Format-Table -AutoSize | Out-String -Width 500).Trim()
    ''
}

function Invoke-SqlFile {
    <#
    Ejecuta un archivo del proyecto, lote por lote (separados por GO).
    CREATE PROCEDURE / TRIGGER / FUNCTION / VIEW al inicio de linea pasan a CREATE OR ALTER,
    asi el objeto se reemplaza sin DROP y conserva sus permisos. Las tablas no se tocan asi:
    un cambio de tabla va con su ALTER escrito a mano en el script de despliegue.
    -Match y -NotMatch (regex) eligen que lotes se ejecutan. Para rehacer una tabla:
    primero el archivo sin sus FKs (-NotMatch 'FOREIGN\s+KEY') y, cuando ya existen todas
    las tablas a las que apunta, solo las FKs (-Match 'FOREIGN\s+KEY').
    #>
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$Match,
        [string]$NotMatch,
        [System.Data.SqlClient.SqlConnection]$Connection,
        [int]$Timeout = 900
    )
    $txt = [IO.File]::ReadAllText($Path)
    $txt = [regex]::Replace($txt, '(?im)^CREATE\s+(PROCEDURE|TRIGGER|FUNCTION|VIEW)\b', 'CREATE OR ALTER $1')
    foreach ($b in [regex]::Split($txt, '(?im)^\s*GO\s*$')) {
        if (-not $b.Trim()) { continue }
        if ($Match -and $b -notmatch $Match) { continue }
        if ($NotMatch -and $b -match $NotMatch) { continue }
        Invoke-Sql -Sql $b -Connection $Connection -Timeout $Timeout
    }
}

function Undo-OpenTransaction {
    <# Para el finally de un ensayo: si quedo una transaccion abierta, la deshace. #>
    param([System.Data.SqlClient.SqlConnection]$Connection)
    if ((Get-SqlValue -Sql 'SELECT @@TRANCOUNT' -Connection $Connection) -gt 0) {
        Invoke-Sql -Sql 'ROLLBACK TRANSACTION;' -Connection $Connection
        'ROLLBACK hecho.'
    }
}

function Get-PretoriaJobs {
    <# Los 4 jobs de SQL Agent de Pretoria. #>
    @('DW_PRT Tables Daily', 'PRETORIA Fact Orders & Stock', 'DW_PRT Tables Monthly', 'PRETORIA Fact Sales')
}

function ConvertTo-SqlNameList([string[]]$Jobs) {
    "N'" + (($Jobs | ForEach-Object { $_.Replace("'", "''") }) -join "',N'") + "'"
}

function Get-RunningJobCount {
    <# Cuantos de esos jobs estan corriendo ahora mismo. #>
    param([Parameter(Mandatory)][string[]]$Jobs, [System.Data.SqlClient.SqlConnection]$Connection)
    $names = ConvertTo-SqlNameList $Jobs
    Get-SqlValue -Connection $Connection -Sql @"
SELECT COUNT(*) FROM msdb.dbo.sysjobactivity a JOIN msdb.dbo.sysjobs j ON j.job_id = a.job_id
WHERE j.name IN ($names) AND a.session_id = (SELECT MAX(session_id) FROM msdb.dbo.syssessions)
  AND a.start_execution_date IS NOT NULL AND a.stop_execution_date IS NULL
"@
}

function Wait-JobWindow {
    <#
    Espera un momento seguro para cambiar algo: ninguno de los jobs corriendo y el minuto
    fuera de las ventanas a evitar. Por defecto se evitan los minutos 05-20 y 25-50, que
    cubren las corridas de Pretoria (:10, :15, :40, :45 de dia; :30 y :45 de noche).
    Quedan libres los minutos 00-05, 20-25 y 50-60.
    #>
    param(
        [Parameter(Mandatory)][string[]]$Jobs,
        [string[]]$AvoidMinutes = @('05-20', '25-50'),
        [int]$PollSeconds = 15,
        [System.Data.SqlClient.SqlConnection]$Connection
    )
    $said = $false
    while ($true) {
        $m = (Get-Date).Minute
        $inWindow = $false
        foreach ($r in $AvoidMinutes) {
            $p = $r -split '-'
            if ($m -ge [int]$p[0] -and $m -lt [int]$p[1]) { $inWindow = $true }
        }
        if (-not $inWindow -and (Get-RunningJobCount -Jobs $Jobs -Connection $Connection) -eq 0) { return }
        if (-not $said) { Write-Host "Esperando una ventana libre (minuto $m)..."; $said = $true }
        Start-Sleep -Seconds $PollSeconds
    }
}

function Start-JobAndWait {
    <# Lanza un job de SQL Agent, espera a que termine, muestra sus pasos y falla si el job fallo. #>
    param([Parameter(Mandatory)][string]$Name, [int]$TimeoutMinutes = 15, [System.Data.SqlClient.SqlConnection]$Connection)
    $job = $Name.Replace("'", "''")
    $hist = "msdb.dbo.sysjobhistory h JOIN msdb.dbo.sysjobs j ON j.job_id = h.job_id WHERE j.name = N'$job'"
    $last = Get-SqlValue -Connection $Connection -Sql "SELECT ISNULL(MAX(h.instance_id), 0) FROM $hist"
    Invoke-Sql -Connection $Connection -Sql "EXEC msdb.dbo.sp_start_job @job_name = N'$job';"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    do {
        Start-Sleep -Seconds 3
        $done = Get-SqlValue -Connection $Connection -Sql "SELECT COUNT(*) FROM $hist AND h.step_id = 0 AND h.instance_id > $last"
    } until ($done -gt 0 -or $sw.Elapsed.TotalMinutes -gt $TimeoutMinutes)
    if ($done -eq 0) { throw "El job $Name no termino en $TimeoutMinutes minutos." }
    Show-Query -Connection $Connection -Title "Corrida manual: $Name ($([int]$sw.Elapsed.TotalSeconds) s)" -Sql @"
SELECT h.step_id Paso, h.step_name Nombre, CASE h.run_status WHEN 1 THEN 'OK' WHEN 0 THEN 'FALLO' ELSE CONVERT(varchar(5), h.run_status) END Estado,
       h.run_duration Dur, LEFT(REPLACE(REPLACE(h.message, CHAR(13), ' '), CHAR(10), ' '), 300) Mensaje
FROM $hist AND h.instance_id > $last ORDER BY h.instance_id
"@
    $ok = Get-SqlValue -Connection $Connection -Sql "SELECT h.run_status FROM $hist AND h.step_id = 0 AND h.instance_id > $last"
    if ($ok -ne 1) { throw "El job $Name fallo." }
}

Export-ModuleMember -Function New-RbiConnection, Connect-Rbi, Disconnect-Rbi, Invoke-Sql, Get-SqlValue, Get-SqlTable, Show-Query,
    Invoke-SqlFile, Undo-OpenTransaction, Get-PretoriaJobs, Get-RunningJobCount, Wait-JobWindow, Start-JobAndWait
