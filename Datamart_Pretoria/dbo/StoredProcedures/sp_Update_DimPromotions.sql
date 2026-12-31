/*==================================================================================================
  dbo.sp_Update_DimPromotions
  Origen : DW_PRT.goal.promotions, solo company_id = 19; entran todas, activas e inactivas
           (la tabla no tiene deleted_at).
  Llave  : PromotionCode = promotion_number
  Campos : PromotionType      = promo_bonification_type: P -> 'BONIFICACION', D -> 'DESCUENTO'
           PromotionCondition = promo_type: P -> 'POR PRODUCTO', M -> 'POR MONTO' (compra minima)
           PromotionScale     = promo_factor: C -> 'UNA', M -> 'VARIAS' (p. ej. "8+1; 15+2")
           PromotionStatus    = promo_status tal como viene (A, I, L, S, D, R)
           Un valor que no esta en esta lista se guarda tal como viene.
           IdSupplier = el de DimSuppliers por el codigo del proveedor; sin cruce -> 0.
  Fila 0 : 'SIN PROMOCION'
  Fija   : PromotionCode = 'MULTIPLE' 'PROMOCIONES MULTIPLES' = la linea de pedido con varias promociones a la
           vez (Fact_Orders.PromotionList dice cuales). Se crea sola y nunca pasa a 'I'.
  Reglas : IsActive = 'A' si status = 'A' y 'I' si no; la que deja de venir en Goal queda con 'I'
           (nunca se borra).
  Fechas : Goal no trae created_at ni updated_at: CreateDate = alta de la fila; UpdateDate lo pone
           el trigger cuando la fila cambia.
  Hechos : las lineas de Goal guardan la promocion por su uuid; DW_PRT.dw.sp_Update_Orders lo cambia por el
           codigo. Las ventas van todavia a 0 'SIN PROMOCION'.
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimPromotions]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalPromotions;
        CREATE TABLE #GoalPromotions (
            PromotionCode      varchar(50)    COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            PromotionName      varchar(150)   COLLATE DATABASE_DEFAULT NULL,
            PromotionType      varchar(20)    COLLATE DATABASE_DEFAULT NULL,
            PromotionCondition varchar(20)    COLLATE DATABASE_DEFAULT NULL,
            PromotionScale     varchar(20)    COLLATE DATABASE_DEFAULT NULL,
            DiscountPercent    decimal(18, 2) NULL,
            StartDate          date           NULL,
            EndDate            date           NULL,
            IdSupplier         smallint       NOT NULL,
            PromotionStatus    varchar(20)    COLLATE DATABASE_DEFAULT NULL,
            IsActive           char(1)        COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalPromotions (
            PromotionCode, PromotionName, PromotionType, PromotionCondition, PromotionScale,
            DiscountPercent, StartDate, EndDate, IdSupplier, PromotionStatus, IsActive)
        SELECT
            LEFT(TRIM(p.promotion_number), 50),
            NULLIF(LEFT(TRIM(p.name), 150), ''),
            CASE TRIM(p.promo_bonification_type)
                WHEN 'P' THEN 'BONIFICACION'
                WHEN 'D' THEN 'DESCUENTO'
                ELSE NULLIF(LEFT(TRIM(p.promo_bonification_type), 20), '') END,
            CASE TRIM(p.promo_type)
                WHEN 'P' THEN 'POR PRODUCTO'
                WHEN 'M' THEN 'POR MONTO'
                ELSE NULLIF(LEFT(TRIM(p.promo_type), 20), '') END,
            CASE TRIM(p.promo_factor)
                WHEN 'C' THEN 'UNA'
                WHEN 'M' THEN 'VARIAS'
                ELSE NULLIF(LEFT(TRIM(p.promo_factor), 20), '') END,
            p.discount_percent,
            p.start_date,
            p.end_date,
            ISNULL(ds.IdSupplier, 0),
            NULLIF(LEFT(TRIM(p.promo_status), 20), ''),
            CASE WHEN TRIM(p.status) = 'A' THEN 'A' ELSE 'I' END
        FROM DW_PRT.goal.promotions p
        LEFT JOIN DW_PRT.goal.suppliers s
            ON s.id = p.supplier_id
        LEFT JOIN dbo.DimSuppliers ds
            ON ds.SupplierCode = TRIM(s.code) COLLATE DATABASE_DEFAULT
        WHERE p.company_id = @CompanyId
          AND NULLIF(TRIM(p.promotion_number), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato; fila 'MULTIPLE' = linea con varias promociones
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimPromotions WHERE IdPromotion = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimPromotions ON;
            INSERT INTO dbo.DimPromotions (IdPromotion, PromotionCode, PromotionName, IdSupplier, IsActive)
            VALUES (0, '-', 'SIN PROMOCION', 0, 'A');
            SET IDENTITY_INSERT dbo.DimPromotions OFF;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.DimPromotions WHERE PromotionCode = 'MULTIPLE')
            INSERT INTO dbo.DimPromotions (PromotionCode, PromotionName, PromotionType, IdSupplier, IsActive)
            VALUES ('MULTIPLE', 'PROMOCIONES MULTIPLES', 'DESCUENTO', 0, 'A');

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las promociones nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimPromotions (
            PromotionCode, PromotionName, PromotionType, PromotionCondition, PromotionScale,
            DiscountPercent, StartDate, EndDate, IdSupplier, PromotionStatus, IsActive)
        SELECT
            s.PromotionCode, s.PromotionName, s.PromotionType, s.PromotionCondition, s.PromotionScale,
            s.DiscountPercent, s.StartDate, s.EndDate, s.IdSupplier, s.PromotionStatus, s.IsActive
        FROM #GoalPromotions s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimPromotions d
            WHERE d.PromotionCode = s.PromotionCode
        )
        ORDER BY s.PromotionCode;

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL).
        --         UpdateDate lo pone el trigger.
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.PromotionName      = s.PromotionName,
                d.PromotionType      = s.PromotionType,
                d.PromotionCondition = s.PromotionCondition,
                d.PromotionScale     = s.PromotionScale,
                d.DiscountPercent    = s.DiscountPercent,
                d.StartDate          = s.StartDate,
                d.EndDate            = s.EndDate,
                d.IdSupplier         = s.IdSupplier,
                d.PromotionStatus    = s.PromotionStatus,
                d.IsActive           = s.IsActive
        FROM dbo.DimPromotions d
        INNER JOIN #GoalPromotions s ON s.PromotionCode = d.PromotionCode
        WHERE NOT EXISTS (
            SELECT d.PromotionName, d.PromotionType, d.PromotionCondition, d.PromotionScale,
                   d.DiscountPercent, d.StartDate, d.EndDate, d.IdSupplier, d.PromotionStatus, d.IsActive
            INTERSECT
            SELECT s.PromotionName, s.PromotionType, s.PromotionCondition, s.PromotionScale,
                   s.DiscountPercent, s.StartDate, s.EndDate, s.IdSupplier, s.PromotionStatus, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no aparece en Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimPromotions d
        WHERE d.IdPromotion <> 0
          AND d.PromotionCode <> 'MULTIPLE'
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalPromotions s WHERE s.PromotionCode = d.PromotionCode);

        COMMIT TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

        THROW;

    END CATCH;
END
GO
