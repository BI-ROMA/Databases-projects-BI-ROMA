/*==================================================================================================
  dbo.sp_Update_Fact_Goals
  Origen  : DW_PRT.dw.Goals (cuota por periodo, sede y proveedor, cargada a mano desde el archivo de
            cuotas) y dbo.Fact_Sales (venta sin IGV, para repartirla)
  Reglas  : - La cuota de cada sede y proveedor (y clase, si dw.Goals la trae) se reparte entre las
              carteras y productos que vendieron ese proveedor en la sede, segun su venta sin IGV del
              periodo de pesos. SaleFactor = parte de la fila en su cuota; GoalxLine = GoalTotal *
              SaleFactor; GoalTotal = cuota de la sede y proveedor (no se suma). La clasificacion
              (linea) es la del producto.
            - Periodo de pesos: el mes anterior a @Period si Fact_Sales tiene venta de ese mes; si no,
              el mismo @Period (p. ej. el primer mes de Pretoria). La sede de la venta es la de su
              territorio. Solo cuentan las combinaciones con venta positiva y con cartera.
            - Cuota de un proveedor sin venta en su sede (en el periodo de pesos): la parte de cada
              cartera sale de su venta total en la sede, y la de cada producto, de la venta del
              proveedor (y clase) en todas las sedes. Si el proveedor no vendio en ninguna sede, va a
              producto 0 y clasificacion 0.
            - La cuota no tiene unidad: por unidad se analiza con la del producto (DimProducts); la
              unidad de cada renglon de venta o pedido (IdUnit) queda solo en esas tablas.
            - Mesa, canal, vendedor, supervisor y jefe de venta = los de la cartera en
              DimHistoryPortfolios de @Period; si la cartera no tiene foto, de DimPortfolios, DimTeams
              y DimSupervisors (como sp_Update_Fact_Sales). Equipo y territorio salen de la mesa.
            - Proveedor que no cruza con DimSuppliers -> 0. Sede que no cruza con DimBranches: no se
              carga y se informa en el mensaje final.
            - Una fila por mes, cartera, proveedor y producto. No va en ningun job: se corre al cargar
              las cuotas del mes (y otra vez si se quiere repartir con la venta de ese momento).
  Uso     : EXEC dbo.sp_Update_Fact_Goals @Period = '202612';
            Si dw.Goals no tiene el periodo, o no hay venta para repartir, avisa y no borra nada.
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_Fact_Goals]
    @Period char(6) = NULL   -- NULL = mes actual (yyyyMM)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @DateKey      int     = CONVERT(int, @Period + '01'),
            @PrevPeriod   char(6) = CONVERT(char(6), DATEADD(MONTH, -1, CONVERT(date, @Period + '01', 112)), 112),
            @WeightPeriod char(6);

    ----------------------------------------------------------------------------------------
    -- PASO 1: sin cuota del periodo no se borra lo ya cargado
    ----------------------------------------------------------------------------------------
    IF NOT EXISTS (SELECT 1 FROM DW_PRT.dw.Goals g WHERE g.Period = @Period)
    BEGIN
        RAISERROR('DW_PRT.dw.Goals no tiene cuotas para el periodo %s. Fact_Goals no se modifico.', 10, 1, @Period) WITH NOWAIT;
        RETURN;
    END

    ----------------------------------------------------------------------------------------
    -- PASO 2: periodo de pesos (mes anterior; si no tiene venta, el mismo mes)
    ----------------------------------------------------------------------------------------
    IF EXISTS (SELECT 1 FROM dbo.Fact_Sales f WHERE f.Period = @PrevPeriod)
        SET @WeightPeriod = @PrevPeriod;
    ELSE IF EXISTS (SELECT 1 FROM dbo.Fact_Sales f WHERE f.Period = @Period)
        SET @WeightPeriod = @Period;
    ELSE
    BEGIN
        RAISERROR('Fact_Sales no tiene venta de %s ni de %s para repartir la cuota. Fact_Goals no se modifico.', 10, 1, @PrevPeriod, @Period) WITH NOWAIT;
        RETURN;
    END

    BEGIN TRY

        DROP TABLE IF EXISTS #Goal, #Base, #Alt, #AltMix, #Dist, #Fact;

        ----------------------------------------------------------------------------------------
        -- PASO 3: cuotas del periodo con los Ids de sede y proveedor
        ----------------------------------------------------------------------------------------
        SELECT
            b.IdBranch,
            ISNULL(s.IdSupplier, 0)                                         AS IdSupplier,
            NULLIF(LTRIM(RTRIM(g.ClassCode)), '') COLLATE DATABASE_DEFAULT   AS ClassCode,
            SUM(g.GoalTotal)                                                AS GoalTotal
        INTO #Goal
        FROM DW_PRT.dw.Goals g
        LEFT JOIN dbo.DimBranches b
            ON b.BranchCode = g.BranchCode COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimSuppliers s
            ON s.SupplierCode = g.SupplierCode COLLATE DATABASE_DEFAULT
        WHERE g.Period = @Period
        GROUP BY b.IdBranch, ISNULL(s.IdSupplier, 0), NULLIF(LTRIM(RTRIM(g.ClassCode)), '') COLLATE DATABASE_DEFAULT;

        IF EXISTS (SELECT 1 FROM #Goal g
                   WHERE g.ClassCode IS NULL
                     AND EXISTS (SELECT 1 FROM #Goal g2
                                 WHERE g2.IdBranch = g.IdBranch AND g2.IdSupplier = g.IdSupplier
                                   AND g2.ClassCode IS NOT NULL))
            THROW 50020, 'DW_PRT.dw.Goals mezcla, para una misma sede y proveedor, cuota de todas las clases y cuota de una clase.', 1;

        ----------------------------------------------------------------------------------------
        -- PASO 4: venta del periodo de pesos por sede, cartera, proveedor, producto y clase
        ----------------------------------------------------------------------------------------
        SELECT
            t.IdBranch,
            f.IdPortfolio,
            f.IdSupplier,
            f.IdClassification,
            f.IdProduct,
            c.ClassCode                                 AS ClassCode,
            CONVERT(float, SUM(f.TotalSaleWithoutIGV))  AS Sale
        INTO #Base
        FROM dbo.Fact_Sales f
        INNER JOIN dbo.DimTerritories t
            ON t.IdTerritory = f.IdTerritory
        INNER JOIN dbo.DimClassifications c
            ON c.IdClassification = f.IdClassification
        WHERE f.Period = @WeightPeriod
          AND t.IdBranch <> 0
          AND f.IdPortfolio <> 0
        GROUP BY t.IdBranch, f.IdPortfolio, f.IdSupplier, f.IdClassification, f.IdProduct, c.ClassCode
        HAVING SUM(f.TotalSaleWithoutIGV) > 0;

        ----------------------------------------------------------------------------------------
        -- PASO 5: reparto normal (filas del proveedor en la sede, y de la clase si la cuota la trae)
        ----------------------------------------------------------------------------------------
        SELECT
            g.IdBranch,
            b.IdPortfolio,
            g.IdSupplier,
            b.IdClassification,
            b.IdProduct,
            g.GoalTotal,
            b.Sale / SUM(b.Sale) OVER (PARTITION BY g.IdBranch, g.IdSupplier, g.ClassCode) AS SaleFactor
        INTO #Dist
        FROM #Goal g
        INNER JOIN #Base b
            ON  b.IdBranch = g.IdBranch
            AND b.IdSupplier = g.IdSupplier
            AND (g.ClassCode IS NULL OR b.ClassCode = g.ClassCode)
        WHERE g.IdBranch IS NOT NULL;

        ----------------------------------------------------------------------------------------
        -- PASO 6: reparto alterno (cuota sin venta del proveedor en su sede): cartera por su venta
        --         total en la sede; producto por la venta del proveedor (y clase) en todas las sedes.
        --         Sin venta del proveedor en ninguna sede: producto 0 y clasificacion 0.
        ----------------------------------------------------------------------------------------
        SELECT g.IdBranch, g.IdSupplier, g.ClassCode, g.GoalTotal
        INTO #Alt
        FROM #Goal g
        WHERE g.IdBranch IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM #Base b
                          WHERE b.IdBranch = g.IdBranch
                            AND b.IdSupplier = g.IdSupplier
                            AND (g.ClassCode IS NULL OR b.ClassCode = g.ClassCode));

        SELECT
            a.IdBranch,
            a.IdSupplier,
            a.ClassCode,
            m.IdClassification,
            m.IdProduct,
            m.Sale / SUM(m.Sale) OVER (PARTITION BY a.IdBranch, a.IdSupplier, a.ClassCode) AS ProductFactor
        INTO #AltMix
        FROM #Alt a
        INNER JOIN (SELECT IdSupplier, IdClassification, IdProduct, ClassCode, SUM(Sale) AS Sale
                    FROM #Base
                    GROUP BY IdSupplier, IdClassification, IdProduct, ClassCode) m
            ON  m.IdSupplier = a.IdSupplier
            AND (a.ClassCode IS NULL OR m.ClassCode = a.ClassCode);

        INSERT INTO #Dist (IdBranch, IdPortfolio, IdSupplier, IdClassification, IdProduct, GoalTotal, SaleFactor)
        SELECT
            a.IdBranch,
            p.IdPortfolio,
            a.IdSupplier,
            ISNULL(x.IdClassification, 0),
            ISNULL(x.IdProduct, 0),
            a.GoalTotal,
            p.Sale / SUM(p.Sale) OVER (PARTITION BY a.IdBranch, a.IdSupplier, a.ClassCode, x.IdProduct)
                * ISNULL(x.ProductFactor, 1)
        FROM #Alt a
        INNER JOIN (SELECT IdBranch, IdPortfolio, SUM(Sale) AS Sale
                    FROM #Base
                    GROUP BY IdBranch, IdPortfolio) p
            ON p.IdBranch = a.IdBranch
        LEFT JOIN #AltMix x
            ON  x.IdBranch = a.IdBranch
            AND x.IdSupplier = a.IdSupplier
            AND ISNULL(x.ClassCode, '') = ISNULL(a.ClassCode, '');

        ----------------------------------------------------------------------------------------
        -- PASO 7: armar el hecho con la estructura de la cartera en el mes de la cuota
        ----------------------------------------------------------------------------------------
        SELECT
            @DateKey                                                AS DateKey,
            @Period                                                 AS Period,
            d.IdPortfolio,
            ISNULL(t.IdTeam, 0)                                     AS IdTeam,
            ISNULL(t.IdTeamGroup, 0)                                AS IdTeamGroup,
            ISNULL(t.IdTerritory, 0)                                AS IdTerritory,
            ISNULL(COALESCE(h.IdChannel, p.IdChannel), 0)           AS IdChannel,
            d.IdSupplier,
            d.IdClassification,
            d.IdProduct,
            ISNULL(COALESCE(h.IdSeller, p.IdSeller), 0)             AS IdSeller,
            ISNULL(COALESCE(h.IdSupervisor, t.IdSupervisor), 0)     AS IdSupervisor,
            ISNULL(COALESCE(h.IdSalesHead, v.IdSalesHead), 0)       AS IdSalesHead,
            SUM(d.GoalTotal)                                        AS GoalTotal,
            CONVERT(numeric(19, 10), SUM(d.SaleFactor))             AS SaleFactor,
            SUM(CONVERT(numeric(19, 6), CONVERT(float, d.GoalTotal) * d.SaleFactor)) AS GoalxLine
        INTO #Fact
        FROM #Dist d
        LEFT JOIN dbo.DimPortfolios p
            ON p.IdPortfolio = d.IdPortfolio
        LEFT JOIN dbo.DimHistoryPortfolios h
            ON h.Period = @Period AND h.IdPortfolio = d.IdPortfolio
        LEFT JOIN dbo.DimTeams t
            ON t.IdTeam = COALESCE(h.IdTeam, p.IdTeam)
        LEFT JOIN dbo.DimSupervisors v
            ON v.IdSupervisor = t.IdSupervisor
        GROUP BY
            d.IdPortfolio, t.IdTeam, t.IdTeamGroup, t.IdTerritory, COALESCE(h.IdChannel, p.IdChannel),
            d.IdSupplier, d.IdClassification, d.IdProduct, COALESCE(h.IdSeller, p.IdSeller),
            COALESCE(h.IdSupervisor, t.IdSupervisor), COALESCE(h.IdSalesHead, v.IdSalesHead);

        ----------------------------------------------------------------------------------------
        -- PASO 8: reemplazar el periodo completo
        ----------------------------------------------------------------------------------------
        BEGIN TRANSACTION;

        DELETE FROM dbo.Fact_Goals WHERE DateKey = @DateKey;

        INSERT INTO dbo.Fact_Goals (
            DateKey, Period, IdPortfolio, IdTeam, IdTeamGroup, IdTerritory, IdChannel, IdSupplier,
            IdClassification, IdProduct, IdSeller, IdSupervisor, IdSalesHead, GoalTotal, SaleFactor,
            GoalxLine, CreateDate, UpdateDate)
        SELECT
            DateKey, Period, IdPortfolio, IdTeam, IdTeamGroup, IdTerritory, IdChannel, IdSupplier,
            IdClassification, IdProduct, IdSeller, IdSupervisor, IdSalesHead, GoalTotal, SaleFactor,
            GoalxLine, GETDATE(), NULL
        FROM #Fact;

        COMMIT TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 9: resumen para el log
        ----------------------------------------------------------------------------------------
        DECLARE @Rows int, @AltGroups int, @NoBranch int, @NoProduct int, @Loaded varchar(30), @Goal varchar(30);

        SELECT @Rows = COUNT(*), @Loaded = CONVERT(varchar(30), CONVERT(decimal(19, 2), SUM(GoalxLine))),
               @NoProduct = SUM(CASE WHEN IdProduct = 0 THEN 1 ELSE 0 END)
        FROM #Fact;
        SELECT @Goal = CONVERT(varchar(30), CONVERT(decimal(19, 2), SUM(GoalTotal))),
               @NoBranch = SUM(CASE WHEN IdBranch IS NULL THEN 1 ELSE 0 END)
        FROM #Goal;
        SELECT @AltGroups = COUNT(*) FROM #Alt;

        RAISERROR('Fact_Goals %s: %d filas, cuota %s de %s, pesos de %s. Repartidas por la venta de la sede: %d. Filas sin producto: %d. Sin sede: %d.',
                  10, 1, @Period, @Rows, @Loaded, @Goal, @WeightPeriod, @AltGroups, @NoProduct, @NoBranch) WITH NOWAIT;

        DROP TABLE IF EXISTS #Goal, #Base, #Alt, #AltMix, #Dist, #Fact;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
