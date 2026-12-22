CREATE procedure [Gloria].[sp_ExtractorGetSales]
AS

begin

    DECLARE @Columnas NVARCHAR(MAX),
            @Consulta NVARCHAR(MAX),
            @Consulta2 NVARCHAR(MAX),
            @Consulta3 NVARCHAR(MAX),
            @Consulta4 NVARCHAR(MAX),
            @periodo_actual NVARCHAR(6),
            @periodo_inicio NVARCHAR(6);

    -- 1. Definir los meses que quieres pivotar
    --    Calcula el primer día del mes de hace 3 meses y lo formatea como 'YYYYMM'
    SET @periodo_actual = FORMAT(GETDATE(), 'yyyyMM');
    SET @periodo_inicio = FORMAT(DATEADD(month, -5, GETDATE()), 'yyyyMM');

    -- 2. Construir la lista de columnas de forma dinámica
    --    Esto generará una cadena como '[202504],[202505],[202506]'
    SELECT @Columnas = STUFF((
        SELECT DISTINCT ',' + QUOTENAME(FORMAT([Periodo_Inicio], 'yyyyMM'))
        FROM
        (
            SELECT DATEADD(month, number, @periodo_inicio + '01') as [Periodo_Inicio]
            FROM master.dbo.spt_values
            WHERE type = 'P' AND number <= 5 -- Queremos 3 meses
        ) as Meses
        FOR XML PATH('')
    ), 1, 1, '');
    print(@Periodo_Inicio)
    print(@periodo_actual)
    print(@columnas)


    delete from Gloria.ExtractorGetSales

    -- 3. Construir la consulta PIVOT completa en una variable de texto
    SET @Consulta =
    N'
    ;WITH dt AS (
        SELECT [Period], IdCustomer, sum(TotalSaleWithIGV) TotalSale
        FROM BI.Datamart_Roma.dbo.Fact_Sales
        WHERE 
            IdSupplier = 16 
            AND [Period] >= '''' + @periodo_inicio +''''
        GROUP BY [Period], IdCustomer
        HAVING sum(TotalSaleWithIGV) > 0
    ), dr as (
        SELECT IdCustomer, ' + @Columnas + '
        FROM
        (
            SELECT [Period], IdCustomer, TotalSale
            FROM dt
        ) AS tbl_dt
        PIVOT
        (
            SUM(TotalSale)
            FOR [Period] IN (' + @Columnas + ')
        ) AS tbl_pivot
    )
    insert into Gloria.ExtractorGetSales
    select 1, null, * from dr
    ';

    -- 4. Ejecutar la consulta dinámica
    EXEC sp_executesql 
        @Consulta, 
        N'@periodo_inicio NVARCHAR(6), @periodo_actual NVARCHAR(6)', 
        @periodo_inicio = @periodo_inicio, 
        @periodo_actual = @periodo_actual;


    -- 3. Construir la consulta PIVOT completa en una variable de texto
    SET @Consulta2 =
    N'
    ;WITH dt AS (
        SELECT [Period], IdCustomer, sum(Weight) TotalWeight
        FROM BI.Datamart_Roma.dbo.Fact_Sales
        WHERE 
            IdSupplier = 16 
            AND [Period] >= '''' + @periodo_inicio +''''
        GROUP BY [Period], IdCustomer
        HAVING sum(Weight) > 0
    ), dr as (
        SELECT IdCustomer, ' + @Columnas + '
        FROM
        (
            SELECT [Period], IdCustomer, TotalWeight
            FROM dt
        ) AS tbl_dt
        PIVOT
        (
            SUM(TotalWeight)
            FOR [Period] IN (' + @Columnas + ')
        ) AS tbl_pivot
    )
    insert into Gloria.ExtractorGetSales
    select 2, null, * from dr
    ';
    
    EXEC sp_executesql 
        @Consulta2, 
        N'@periodo_inicio NVARCHAR(6), @periodo_actual NVARCHAR(6)', 
        @periodo_inicio = @periodo_inicio, 
        @periodo_actual = @periodo_actual;

    -- 4. Construir la consulta PIVOT completa en una variable de texto
    SET @Consulta3 =
    N'
    ;WITH dt AS (
        SELECT a.[Period], a.IdCustomer, count(DISTINCT b.docentry) TotalDocuments
        FROM BI.Datamart_Roma.dbo.Fact_Sales a
        INNER JOIN BI.Datamart_Roma.dbo.DimDocuments b ON a.IdDocument = b.IdDocument
        WHERE 
            b.TypeSale = ''V''
            and a.IdSupplier = 16 
            and a.[Period] >= '''' + @periodo_inicio +''''
        GROUP BY a.[Period], a.IdCustomer
    ), dr as (
        SELECT IdCustomer, ' + @Columnas + '
        FROM
        (
            SELECT [Period], IdCustomer, TotalDocuments
            FROM dt
        ) AS tbl_dt
        PIVOT
        (
            SUM(TotalDocuments)
            FOR [Period] IN (' + @Columnas + ')
        ) AS tbl_pivot
    )
    insert into Gloria.ExtractorGetSales
    select 3, null, * from dr
    ';

    EXEC sp_executesql 
        @Consulta3, 
        N'@periodo_inicio NVARCHAR(6), @periodo_actual NVARCHAR(6)', 
        @periodo_inicio = @periodo_inicio, 
        @periodo_actual = @periodo_actual;
        -- 5. Construir la consulta PIVOT completa en una variable de texto
    SET @Consulta4 =
    N'
    ;WITH dt AS (
        SELECT a.[Period], a.IdCustomer, count(DISTINCT a.IdProduct) TotalProducts
        FROM BI.Datamart_Roma.dbo.Fact_Sales a
        INNER JOIN BI.Datamart_Roma.dbo.DimDocuments b ON a.IdDocument = b.IdDocument
        WHERE 
            b.TypeSale = ''V''
            and a.IdSupplier = 16 
            and a.[Period] >= '''' + @periodo_inicio +''''
        GROUP BY a.[Period], a.IdCustomer
    ), dr as (
        SELECT IdCustomer, ' + @Columnas + '
        FROM
        (
            SELECT [Period], IdCustomer, TotalProducts
            FROM dt
        ) AS tbl_dt
        PIVOT
        (
            SUM(TotalProducts)
            FOR [Period] IN (' + @Columnas + ')
        ) AS tbl_pivot
    )
    insert into Gloria.ExtractorGetSales
    select 4, null, * from dr
    ';



    -- 5. Ejecutar la consulta dinámica
    EXEC sp_executesql 
        @Consulta4, 
        N'@periodo_inicio NVARCHAR(6), @periodo_actual NVARCHAR(6)', 
        @periodo_inicio = @periodo_inicio, 
        @periodo_actual = @periodo_actual;


    update a 
        set a.CustomerCodeX = b.CustomerCodeX
    from Gloria.ExtractorGetSales a
    inner join BI.Datamart_Roma.dbo.DimCustomers b on a.IdCustomer = b.IdCustomer
    
end

GO

