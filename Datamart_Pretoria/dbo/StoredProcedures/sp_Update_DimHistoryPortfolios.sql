/*==================================================================================================
  dbo.sp_Update_DimHistoryPortfolios
  Foto mensual de las carteras: que vendedor, mesa, canal, supervisor y jefe de venta tenia cada una.
  Origen : DimPortfolios, DimTeams y DimSupervisors (Goal solo guarda la asignacion actual)
  Cierre : la foto del mes se actualiza hasta el dia 25, como en Roma, y despues queda fija.
           Si el mes todavia no tiene foto, se crea aunque ya haya pasado el dia 25.
  Reglas : entran las carteras activas. Si una se desactiva en el mes no se borra: queda con 'I'.
  DateKey: primer dia del mes (yyyyMM01), para cruzar la foto con DimDates y con los hechos del mes.
  Fechas : CreateDate y UpdateDate son de esta tabla, no de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimHistoryPortfolios]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CloseDay tinyint = 25,   -- ultimo dia en que se actualiza la foto del mes
            @Period   char(6) = CONVERT(char(6), GETDATE(), 112);

    DECLARE @DateKey int = CONVERT(int, @Period + '01');   -- primer dia del mes

    IF DAY(GETDATE()) > @CloseDay AND EXISTS (SELECT 1 FROM dbo.DimHistoryPortfolios WHERE Period = @Period)
        RETURN;

    BEGIN TRY

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 1: insertar las carteras activas que aun no estan en la foto del mes
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimHistoryPortfolios (
            DateKey, Period, IdPortfolio, IdSeller, IdTeam, IdChannel, IdSupervisor, IdSalesHead, IsActive)
        SELECT
            @DateKey, @Period, p.IdPortfolio, p.IdSeller, p.IdTeam, p.IdChannel, t.IdSupervisor, v.IdSalesHead, p.IsActive
        FROM dbo.DimPortfolios p
        INNER JOIN dbo.DimTeams t ON t.IdTeam = p.IdTeam
        INNER JOIN dbo.DimSupervisors v ON v.IdSupervisor = t.IdSupervisor
        WHERE p.IdPortfolio <> 0
          AND p.IsActive = 'A'
          AND NOT EXISTS (
            SELECT 1 FROM dbo.DimHistoryPortfolios h
            WHERE h.Period = @Period AND h.IdPortfolio = p.IdPortfolio
        );

        ----------------------------------------------------------------------------------------
        -- PASO 2: actualizar solo las filas del mes que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE h
            SET h.IdSeller     = p.IdSeller,
                h.IdTeam       = p.IdTeam,
                h.IdChannel    = p.IdChannel,
                h.IdSupervisor = t.IdSupervisor,
                h.IdSalesHead  = v.IdSalesHead,
                h.IsActive     = p.IsActive,
                h.UpdateDate   = GETDATE()
        FROM dbo.DimHistoryPortfolios h
        INNER JOIN dbo.DimPortfolios p ON p.IdPortfolio = h.IdPortfolio
        INNER JOIN dbo.DimTeams t ON t.IdTeam = p.IdTeam
        INNER JOIN dbo.DimSupervisors v ON v.IdSupervisor = t.IdSupervisor
        WHERE h.Period = @Period
          AND NOT EXISTS (
            SELECT h.IdSeller, h.IdTeam, h.IdChannel, h.IdSupervisor, h.IdSalesHead, h.IsActive
            INTERSECT
            SELECT p.IdSeller, p.IdTeam, p.IdChannel, t.IdSupervisor, v.IdSalesHead, p.IsActive
        );

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
