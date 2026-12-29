/*==================================================================================================
  dbo.sp_Update_DimPromotions
  Origen : DW_PRT.goal.order_lines (promotion_code), solo company_id = 19, status = 'A' y sin
           deleted_at. Goal no tiene tabla de promociones cargada.
  Llave  : PromotionCode (en Goal es un UUID)
  Nombre : Goal no trae nombre de promocion: PromotionName = el codigo hasta que haya fuente.
  Tipo   : 'BONIFICACION' si alguna linea con ese codigo es BONIFICATION; si no, 'DESCUENTO'.
           DiscountPercent = el mayor promotion_percent visto.
  Fila 0 : 'SIN PROMOCION'
  Reglas : un codigo que deja de aparecer en Goal queda con 'I' (nunca se borra).
  Fechas : CreateDate = primera linea con el codigo; UpdateDate = ultima actualizacion en Goal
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
            PromotionCode   varchar(50)    COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            PromotionName   varchar(150)   COLLATE DATABASE_DEFAULT NULL,
            PromotionType   varchar(20)    COLLATE DATABASE_DEFAULT NULL,
            DiscountPercent decimal(18, 2) NULL,
            CreateDate      datetime       NULL,
            UpdateDate      datetime       NULL,
            IsActive        char(1)        COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalPromotions (
            PromotionCode, PromotionName, PromotionType, DiscountPercent, CreateDate, UpdateDate, IsActive)
        SELECT
            x.Code,
            ISNULL(MAX(NULLIF(LEFT(TRIM(l.promotion_name), 150), '')), x.Code),
            CASE WHEN MAX(CASE WHEN l.line_type = 'BONIFICATION' THEN 1 ELSE 0 END) = 1
                 THEN 'BONIFICACION' ELSE 'DESCUENTO' END,
            MAX(l.promotion_percent),
            MIN(l.created_at),
            MAX(l.updated_at),
            'A'
        FROM DW_PRT.goal.order_lines l
        CROSS APPLY (VALUES (LEFT(TRIM(l.promotion_code), 50))) x (Code)
        WHERE l.company_id = @CompanyId
          AND l.status = 'A'
          AND l.deleted_at IS NULL
          AND NULLIF(x.Code, '') IS NOT NULL
        GROUP BY x.Code;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimPromotions WHERE IdPromotion = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimPromotions ON;
            INSERT INTO dbo.DimPromotions (IdPromotion, PromotionCode, PromotionName, IsActive)
            VALUES (0, '-', 'SIN PROMOCION', 'A');
            SET IDENTITY_INSERT dbo.DimPromotions OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar las promociones nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimPromotions (
            PromotionCode, PromotionName, PromotionType, DiscountPercent, CreateDate, UpdateDate, IsActive)
        SELECT
            s.PromotionCode, s.PromotionName, s.PromotionType, s.DiscountPercent, s.CreateDate,
            s.UpdateDate, s.IsActive
        FROM #GoalPromotions s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimPromotions d
            WHERE d.PromotionCode = s.PromotionCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.PromotionName   = s.PromotionName,
                d.PromotionType   = s.PromotionType,
                d.DiscountPercent = s.DiscountPercent,
                d.CreateDate      = s.CreateDate,
                d.UpdateDate      = s.UpdateDate,
                d.IsActive        = s.IsActive
        FROM dbo.DimPromotions d
        INNER JOIN #GoalPromotions s ON s.PromotionCode = d.PromotionCode
        WHERE NOT EXISTS (
            SELECT d.PromotionName, d.PromotionType, d.DiscountPercent, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.PromotionName, s.PromotionType, s.DiscountPercent, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no aparece en Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimPromotions d
        WHERE d.IdPromotion <> 0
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
