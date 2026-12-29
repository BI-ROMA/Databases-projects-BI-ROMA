/*==================================================================================================
  dbo.sp_Update_DimChannels
  Origen : DW_PRT.goal.customer_channels, status = 'A', solo los canales que usa alguna cartera
           activa de company_id = 19. La tabla de Goal no tiene company_id: mezcla canales de otras
           empresas, datos de prueba y codigos repetidos.
  Fila 0 : 'SIN CANAL'
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimChannels]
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
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalChannels;
        CREATE TABLE #GoalChannels (
            ChannelCode varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            ChannelName varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate  datetime     NULL,
            UpdateDate  datetime     NULL,
            IsActive    char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalChannels (
            ChannelCode, ChannelName, CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(c.code),
            LEFT(TRIM(c.name), 100),
            c.created_at,
            c.updated_at,
            'A'
        FROM DW_PRT.goal.customer_channels c
        WHERE c.status = 'A'
          AND NULLIF(TRIM(c.code), '') IS NOT NULL
          AND EXISTS (SELECT 1 FROM DW_PRT.goal.portfolios p
                      WHERE p.customer_channel_id = c.id AND p.company_id = @CompanyId AND p.status = 'A');

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimChannels WHERE IdChannel = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimChannels ON;
            INSERT INTO dbo.DimChannels (
                IdChannel, ChannelCode, ChannelName, IsActive)
            VALUES (
                0, '-', 'SIN CANAL', 'A');
            SET IDENTITY_INSERT dbo.DimChannels OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los canales nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimChannels (
            ChannelCode, ChannelName, CreateDate, UpdateDate, IsActive)
        SELECT
            s.ChannelCode, s.ChannelName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalChannels s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimChannels d
            WHERE d.ChannelCode = s.ChannelCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.ChannelName = s.ChannelName,
                d.CreateDate  = s.CreateDate,
                d.UpdateDate  = s.UpdateDate,
                d.IsActive    = s.IsActive
        FROM dbo.DimChannels d
        INNER JOIN #GoalChannels s ON s.ChannelCode = d.ChannelCode
        WHERE NOT EXISTS (
            SELECT d.ChannelName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.ChannelName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimChannels d
        WHERE d.IdChannel <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalChannels s WHERE s.ChannelCode = d.ChannelCode);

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
