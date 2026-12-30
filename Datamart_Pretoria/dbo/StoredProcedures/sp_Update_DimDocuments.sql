/*==================================================================================================
  dbo.sp_Update_DimDocuments
  Origen : DW_PRT.goal.sales_invoices (comprobantes de venta), solo company_id = 19 y sin deleted_at.
           Entran los validos y los anulados: DocumentStatus dice cual es cual ('posted' / 'voided').
  Periodo: el de la fecha del pedido (como Fact_Sales); invoice_date si el comprobante no tiene pedido.
  Requiere: DimOrders del mismo periodo; el pedido se busca por su numero (no encontrado -> IdOrder 0)
  Llave  : DocumentCode (BR01-00000001)
  Tipo   : document_type_sunat 01 = FT, 03 = BV, 07 = NC, 08 = ND
  Fila 0 : 'SIN DOCUMENTO'
  Reglas : un comprobante del periodo que deja de venir en Goal queda con 'I' (nunca se borra).
  Uso    : lo llama sp_Update_Fact_Sales con su periodo.
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimDocuments]
    @Period char(6) = NULL   -- NULL = mes actual (yyyyMM)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
    DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalDocuments;
        CREATE TABLE #GoalDocuments (
            DocumentCode   varchar(30) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            DocumentType   char(2)     COLLATE DATABASE_DEFAULT NULL,
            Series         varchar(10) COLLATE DATABASE_DEFAULT NULL,
            Number         varchar(20) COLLATE DATABASE_DEFAULT NULL,
            DocumentDate   date        NULL,
            DocumentStatus varchar(20) COLLATE DATABASE_DEFAULT NULL,
            IdOrder        int         NOT NULL,
            CreateDate     datetime    NULL,
            UpdateDate     datetime    NULL,
            IsActive       char(1)     COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalDocuments (
            DocumentCode, DocumentType, Series, Number, DocumentDate, DocumentStatus, IdOrder,
            CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(si.document_code),
            CASE TRIM(si.document_type_sunat)
                WHEN '01' THEN 'FT'
                WHEN '03' THEN 'BV'
                WHEN '07' THEN 'NC'
                WHEN '08' THEN 'ND'
                ELSE NULLIF(LEFT(TRIM(si.document_type_sunat), 2), '') END,
            NULLIF(LEFT(TRIM(si.series), 10), ''),
            COALESCE(NULLIF(LEFT(TRIM(si.correlative_number), 20), ''), CONVERT(varchar(20), si.document_number)),
            si.invoice_date,
            NULLIF(LEFT(TRIM(si.status), 20), ''),
            ISNULL(dor.IdOrder, 0),
            si.created_at,
            si.updated_at,
            'A'
        FROM DW_PRT.goal.sales_invoices si
        LEFT JOIN DW_PRT.goal.orders o
            ON o.id = si.order_id AND o.company_id = @CompanyId
        LEFT JOIN dbo.DimOrders dor
            ON dor.OrderCode = CONVERT(varchar(50), o.order_number)
        WHERE si.company_id = @CompanyId
          AND si.deleted_at IS NULL
          AND ISNULL(o.order_date, si.invoice_date) >= @Ini
          AND ISNULL(o.order_date, si.invoice_date) <  @Fin
          AND NULLIF(TRIM(si.document_code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimDocuments WHERE IdDocument = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimDocuments ON;
            INSERT INTO dbo.DimDocuments (IdDocument, DocumentCode, IdOrder, IsActive)
            VALUES (0, 'SIN DOCUMENTO', 0, 'A');
            SET IDENTITY_INSERT dbo.DimDocuments OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los comprobantes nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimDocuments (
            DocumentCode, DocumentType, Series, Number, DocumentDate, DocumentStatus, IdOrder,
            CreateDate, UpdateDate, IsActive)
        SELECT
            s.DocumentCode, s.DocumentType, s.Series, s.Number, s.DocumentDate, s.DocumentStatus,
            s.IdOrder, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalDocuments s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimDocuments d
            WHERE d.DocumentCode = s.DocumentCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.DocumentType   = s.DocumentType,
                d.Series         = s.Series,
                d.Number         = s.Number,
                d.DocumentDate   = s.DocumentDate,
                d.DocumentStatus = s.DocumentStatus,
                d.IdOrder        = s.IdOrder,
                d.CreateDate     = s.CreateDate,
                d.UpdateDate     = s.UpdateDate,
                d.IsActive       = s.IsActive
        FROM dbo.DimDocuments d
        INNER JOIN #GoalDocuments s ON s.DocumentCode = d.DocumentCode
        WHERE NOT EXISTS (
            SELECT d.DocumentType, d.Series, d.Number, d.DocumentDate, d.DocumentStatus, d.IdOrder,
                   d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.DocumentType, s.Series, s.Number, s.DocumentDate, s.DocumentStatus, s.IdOrder,
                   s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para los comprobantes del periodo que ya no vienen de Goal
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimDocuments d
        LEFT JOIN dbo.DimOrders o ON o.IdOrder = d.IdOrder AND d.IdOrder <> 0
        WHERE d.IdDocument <> 0
          AND ISNULL(o.OrderDate, d.DocumentDate) >= @Ini
          AND ISNULL(o.OrderDate, d.DocumentDate) <  @Fin
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalDocuments s WHERE s.DocumentCode = d.DocumentCode);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
