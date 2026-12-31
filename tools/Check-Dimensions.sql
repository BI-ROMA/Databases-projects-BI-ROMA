/*==================================================================================================
  Check-Dimensions.sql: diagnostico de las dimensiones de Datamart_Pretoria. Solo lee.
  Uso  : abrirlo en SSMS contra RBI y ejecutarlo completo (unos 20 segundos).
  Leer : los bloques 1, 7 y 8 informan; en los demas, cero filas = todo bien. Son normales: en el 3,
         IdPromotion (las lineas sin promocion; en Fact_Sales, todas por ahora) e IdUbigeo; en el 5,
         ProductCodeX, la direccion y las coordenadas del cliente, la fila 'PROMOCIONES MULTIPLES' y la
         anulacion de los pedidos que no estan anulados.
         El bloque 4 da dos resultados.
==================================================================================================*/
USE Datamart_Pretoria;
SET NOCOUNT ON;
SET ANSI_WARNINGS OFF;   -- sin avisos de NULL en los SUM
DECLARE @sql nvarchar(max);

-- Dimensiones y su llave de negocio
DECLARE @Dim TABLE (Tabla sysname PRIMARY KEY, Id sysname NULL, Llave nvarchar(100) NOT NULL, Activo sysname NULL);
INSERT INTO @Dim (Tabla, Id, Llave) VALUES
    ('DimBranches', 'IdBranch', 'BranchCode'),            ('DimBrands', 'IdBrand', 'BrandCode'),
    ('DimBusinessType', 'IdBusinessType', 'CONCAT(BusinessTypeCode, ''|'', SubBusinessTypeCode)'),
    ('DimCalendar', NULL, '[Date]'),                      ('DimDates', NULL, '[Date]'),
    ('DimChannels', 'IdChannel', 'ChannelCode'),          ('DimClassifications', 'IdClassification', 'LineCode'),
    ('DimCustomers', 'IdCustomer', 'CustomerCodeX'),      ('DimHistoryPortfolios', NULL, 'CONCAT(Period, ''|'', IdPortfolio)'),
    ('DimIDTypes', 'IdIDType', 'IDTypeCode'),             ('DimOptions', 'IdOption', 'IsOption'),
    ('DimPortfolios', 'IdPortfolio', 'PortfolioCode'),    ('DimProducts', 'IdProduct', 'ProductCode'),
    ('DimPromotions', 'IdPromotion', 'PromotionCode'),    ('DimSaleTypes', 'IdSaleType', 'SaleTypeCode'),
    ('DimSalesHeads', 'IdSalesHead', 'SalesHeadCode'),    ('DimSellers', 'IdSeller', 'SellerCode'),
    ('DimSupervisors', 'IdSupervisor', 'SupervisorCode'), ('DimSuppliers', 'IdSupplier', 'SupplierCode'),
    ('DimTeamGroups', 'IdTeamGroup', 'TeamGroupCode'),    ('DimTeams', 'IdTeam', 'TeamCode'),
    ('DimTerritories', 'IdTerritory', 'TerritoryCode'),   ('DimUbigeos', 'IdUbigeo', 'UbigeoCode'),
    ('DimUnits', 'IdUnit', 'UnitCode'),                   ('DimVisitDay', 'IdVisitDay', 'VisitDayCode'),
    ('DimWarehouses', 'IdWarehouse', 'WarehouseCode'),    ('DimOrders', 'IdOrder', 'OrderCode');
UPDATE d SET Activo = c.name
FROM @Dim d INNER JOIN sys.columns c ON c.object_id = OBJECT_ID('dbo.' + d.Tabla) AND c.name IN ('IsActive', 'Active');

-- 1. Conteos: fila 0, activas, inactivas, estado fuera de A/I, llave vacia y llave repetida
SELECT @sql = STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    'SELECT ''', Tabla, ''' AS Tabla, COUNT(*) AS Filas, ',
    IIF(Id IS NULL, 'NULL', CONCAT('SUM(IIF(', Id, ' = 0, 1, 0))')), ' AS Fila0, ',
    IIF(Activo IS NULL, 'NULL', CONCAT('SUM(IIF(', Activo, ' = ''A'', 1, 0))')), ' AS Activas, ',
    IIF(Activo IS NULL, 'NULL', CONCAT('SUM(IIF(', Activo, ' = ''I'', 1, 0))')), ' AS Inactivas, ',
    IIF(Activo IS NULL, 'NULL', CONCAT('SUM(IIF(', Activo, ' IN (''A'', ''I''), 0, 1))')), ' AS EstadoRaro, ',
    'SUM(IIF(NULLIF(TRIM(CONVERT(varchar(100), ', Llave, ')), '''') IS NULL, 1, 0)) AS LlaveVacia, ',
    'COUNT(*) - COUNT(DISTINCT ', Llave, ') AS LlaveRepetida FROM dbo.', Tabla)), ' UNION ALL ') WITHIN GROUP (ORDER BY Tabla)
FROM @Dim;
EXEC (@sql);

-- 2. Huerfanos: cada FK de dbo y cada relacion del cubo (columna del hecho que es llave de una vista Dim)
WITH r AS (
    SELECT 'dbo' AS Esq, OBJECT_NAME(k.parent_object_id) AS Hijo, COL_NAME(k.parent_object_id, k.parent_column_id) AS Col,
           OBJECT_NAME(k.referenced_object_id) AS Padre, COL_NAME(k.referenced_object_id, k.referenced_column_id) AS Llave
    FROM sys.foreign_key_columns k
    UNION ALL
    SELECT 'cube', f.name, fc.name, d.name, dc.name
    FROM sys.views f
    INNER JOIN sys.columns fc ON fc.object_id = f.object_id
    INNER JOIN sys.columns dc ON dc.name = fc.name AND dc.column_id = 1
    INNER JOIN sys.views d ON d.object_id = dc.object_id AND d.schema_id = f.schema_id
    WHERE f.schema_id = SCHEMA_ID('cube') AND f.name LIKE 'Fact%' AND d.name LIKE 'Dim%' AND d.name <> 'DimCalendar'
)
SELECT @sql = CONCAT('SELECT * FROM (', STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    'SELECT ''', Esq, '.', Hijo, ''' AS Tabla, ''', Col, ''' AS Columna, ''', Padre, ''' AS Dimension, COUNT_BIG(*) AS Huerfanos FROM ',
    Esq, '.', Hijo, ' f WHERE ', IIF(Esq = 'dbo', CONCAT('f.', Col, ' IS NOT NULL AND '), ''),
    'NOT EXISTS (SELECT 1 FROM ', Esq, '.', Padre, ' d WHERE d.', Llave, ' = f.', Col, ')')), ' UNION ALL '), ') x WHERE Huerfanos > 0')
FROM r;
EXEC (@sql);

-- 3. Lineas de los hechos que no cruzaron con su dimension (Id 0)
SELECT @sql = CONCAT('SELECT * FROM (', STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    'SELECT ''', t.name, ''' AS Hecho, ''', c.name, ''' AS Columna, SUM(IIF(', c.name, ' = 0, 1, 0)) AS LineasEn0, COUNT(*) AS Lineas FROM dbo.', t.name)), ' UNION ALL '),
    ') x WHERE LineasEn0 > 0 ORDER BY Hecho, LineasEn0 DESC')
FROM sys.tables t INNER JOIN sys.columns c ON c.object_id = t.object_id
WHERE t.name LIKE 'Fact%' AND c.name LIKE 'Id%';
EXEC (@sql);

-- 4. Fechas fuera de rango: antes de 2020, CreateDate/UpdateDate en el futuro u otra fecha a mas de 2 anios
SELECT @sql = CONCAT('SELECT * FROM (', STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    'SELECT ''', t.name, ''' AS Tabla, ''', c.name, ''' AS Columna, MIN(', c.name, ') AS Minima, MAX(', c.name, ') AS Maxima, SUM(IIF(', c.name, ' < ''20200101'' OR ', c.name, ' > ',
    IIF(c.name IN ('CreateDate', 'UpdateDate'), 'DATEADD(DAY, 1, GETDATE())', 'DATEADD(YEAR, 2, GETDATE())'), ', 1, 0)) AS FueraDeRango FROM dbo.', t.name)), ' UNION ALL '),
    ') x WHERE FueraDeRango > 0')
FROM sys.tables t INNER JOIN sys.columns c ON c.object_id = t.object_id
WHERE t.name LIKE 'Dim%' AND t.name NOT LIKE 'DimX%' AND TYPE_NAME(c.user_type_id) IN ('date', 'datetime', 'datetime2');
EXEC (@sql);

--    UpdateDate anterior a CreateDate
SELECT @sql = CONCAT('SELECT * FROM (', STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    'SELECT ''', t.name, ''' AS Tabla, SUM(IIF(UpdateDate < CreateDate, 1, 0)) AS UpdateAntesDeCreate FROM dbo.', t.name)), ' UNION ALL '),
    ') x WHERE UpdateAntesDeCreate > 0')
FROM sys.tables t
WHERE t.name LIKE 'Dim%' AND COL_LENGTH('dbo.' + t.name, 'CreateDate') IS NOT NULL AND COL_LENGTH('dbo.' + t.name, 'UpdateDate') IS NOT NULL;
EXEC (@sql);

-- 5. Columnas con NULL en las vistas de dimension del cubo, sin contar la fila 0
SELECT @sql = CONCAT('SELECT * FROM (', STRING_AGG(CONVERT(nvarchar(max), CONCAT(
    'SELECT ''', v.name, ''' AS Vista, ''', c.name, ''' AS Columna, SUM(IIF(', QUOTENAME(c.name), ' IS NULL, 1, 0)) AS Nulos, COUNT(*) AS Filas FROM cube.', v.name,
    IIF(k.name LIKE 'Id%', CONCAT(' WHERE ', k.name, ' <> 0'), ''))), ' UNION ALL '), ') x WHERE Nulos > 0 ORDER BY Vista, Nulos DESC')
FROM sys.views v
INNER JOIN sys.columns c ON c.object_id = v.object_id AND c.is_nullable = 1
INNER JOIN sys.columns k ON k.object_id = v.object_id AND k.column_id = 1
WHERE v.schema_id = SCHEMA_ID('cube') AND v.name LIKE 'Dim%';
EXEC (@sql);

-- 6. Calendario: feriados con venta, dias habiles sin venta y dias que faltan en DimDates
WITH v AS (SELECT DateKey, SUM(TotalSaleWithoutIGV) AS Venta FROM dbo.Fact_Sales GROUP BY DateKey)
SELECT d.[Date], d.DayName, IIF(v.DateKey IS NULL, 'habil sin venta', 'feriado con venta') AS Caso, v.Venta
FROM dbo.DimDates d
LEFT JOIN v ON v.DateKey = d.DateKey
WHERE d.DateKey BETWEEN (SELECT MIN(DateKey) FROM v) AND (SELECT MAX(DateKey) FROM v)
  AND ((d.Holiday = 1 AND v.DateKey IS NOT NULL) OR (d.Holiday = 0 AND v.DateKey IS NULL))
UNION ALL
SELECT c.[Date], NULL, 'falta en DimDates', NULL
FROM dbo.DimCalendar c
WHERE c.[Date] < CAST(GETDATE() AS date) AND NOT EXISTS (SELECT 1 FROM dbo.DimDates d WHERE d.[Date] = c.[Date]);

-- 7. Goal contra las dimensiones, y cuando cargo Airbyte (hora de Peru). Con un aviso, sp_Update_AllDimensions
--    se detiene sin tocar nada: tabla vacia, con dos cargas a la vez o con menos de la mitad de las activas
DECLARE @Goal TABLE (Tabla sysname PRIMARY KEY, Dim sysname NOT NULL, Cuenta nvarchar(50) NOT NULL, PorEmpresa bit NOT NULL);
INSERT INTO @Goal VALUES
    ('branches', 'DimBranches', '*', 1), ('brands', 'DimBrands', '*', 1), ('business_partners', 'DimCustomers', 'DISTINCT CustomerCode', 1),
    ('business_partner_addresses', 'DimCustomers', '*', 1), ('business_types', 'DimBusinessType', '*', 0),
    ('customer_channels', 'DimChannels', '*', 0), ('employees', 'DimSupervisors', '*', 1), ('portfolios', 'DimPortfolios', '*', 1),
    ('product_clasifications', 'DimClassifications', '*', 1), ('products', 'DimProducts', '*', 1), ('promotions', 'DimPromotions', '*', 1),
    ('sales_schedules', 'DimVisitDay', '*', 1), ('sales_team_groups', 'DimTeams', '*', 1), ('sales_teams', 'DimTeamGroups', '*', 0),
    ('sellers', 'DimSellers', '*', 1), ('suppliers', 'DimSuppliers', '*', 1), ('ubigeos', 'DimUbigeos', '*', 0),
    ('unit_measures', 'DimUnits', '*', 1), ('warehouses', 'DimWarehouses', '*', 1);
SELECT @sql = CONCAT('SELECT Tabla, EnGoal, EnDimension, Activas, Cargas, UltimaCarga, DATEDIFF(HOUR, UltimaCarga, GETDATE()) AS Horas, ',
    'CASE WHEN EnGoal = 0 THEN ''VACIA'' WHEN Cargas > 1 THEN ''CARGANDO'' WHEN EnGoal < Activas / 2.0 THEN ''INCOMPLETA'' ELSE '''' END AS Aviso FROM (',
    STRING_AGG(CONVERT(nvarchar(max), CONCAT(
        'SELECT ''', Tabla, ''' AS Tabla, ', IIF(PorEmpresa = 1, 'ISNULL(SUM(IIF(company_id = 19, 1, 0)), 0)', 'COUNT(*)'), ' AS EnGoal, ',
        '(SELECT COUNT(', Cuenta, ') - 1 FROM dbo.', Dim, ') AS EnDimension, ',
        '(SELECT COUNT(', Cuenta, ') FROM dbo.', Dim, ' WHERE ', IIF(Dim = 'DimWarehouses', 'Active', 'IsActive'), ' = ''A'') AS Activas, ',
        'COUNT(DISTINCT _airbyte_generation_id) AS Cargas, DATEADD(HOUR, -5, DATEADD(SECOND, MAX(_airbyte_extracted_at) / 1000, ''19700101'')) AS UltimaCarga ',
        'FROM DW_PRT.goal.', Tabla)), ' UNION ALL '), ') x ORDER BY Aviso DESC, Tabla')
FROM @Goal;
EXEC (@sql);

-- 8. Objetos y opciones que hay que mirar
SELECT 'FK deshabilitada o sin validar' AS Caso, name COLLATE DATABASE_DEFAULT AS Detalle
FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1
UNION ALL
SELECT 'CHECK deshabilitado o sin validar', name COLLATE DATABASE_DEFAULT FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1
UNION ALL
SELECT 'Trigger deshabilitado', name COLLATE DATABASE_DEFAULT FROM sys.triggers WHERE is_disabled = 1 AND parent_class = 1
UNION ALL
SELECT 'Dimension sin indice unico en su llave', t.name COLLATE DATABASE_DEFAULT
FROM sys.tables t
WHERE t.name LIKE 'Dim%' AND t.name NOT LIKE 'DimX%' AND t.name <> 'DimHistoryPortfolios'   -- su PK ya es la llave
  AND NOT EXISTS (SELECT 1 FROM sys.indexes i WHERE i.object_id = t.object_id AND i.is_unique = 1 AND i.is_primary_key = 0)
UNION ALL
SELECT CONCAT('Base ', d.name) COLLATE DATABASE_DEFAULT,
       CONCAT(d.recovery_model_desc, ', ', d.page_verify_option_desc, ', datos ', SUM(IIF(f.type = 0, f.size, 0)) / 128,
              ' MB, log ', SUM(IIF(f.type = 1, f.size, 0)) / 128, ' MB') COLLATE DATABASE_DEFAULT
FROM sys.databases d INNER JOIN sys.master_files f ON f.database_id = d.database_id
WHERE d.name IN ('DW_PRT', 'Datamart_Pretoria')
GROUP BY d.name, d.recovery_model_desc, d.page_verify_option_desc;

-- 9. Pasos de carga que no terminaron bien en los ultimos 7 dias
SELECT StepName, SUM(IIF([Status] = 'ERROR', 1, 0)) AS Errores, SUM(IIF([Status] = 'SKIPPED', 1, 0)) AS Saltados, MAX(ErrorMessage) AS Mensaje
FROM dbo.DimXProcessETL
WHERE StartedAt >= DATEADD(DAY, -7, GETDATE())
GROUP BY StepName HAVING SUM(IIF([Status] <> 'OK', 1, 0)) > 0;
