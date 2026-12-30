
/*==================================================================================================
  dbo.sp_Update_DimDates
  Llena DimDates (hasta hoy) y DimCalendar (hasta fin del proximo año, para marcar feriados con
  anticipacion). Igual al de Roma, salvo que aqui hay un feriado por sede.
  Manual : DimCalendar.FlHolidayChiclayo, FlHolidayJaen, FlHolidayPiura (1 = no habil).
  Regla  : DimDates lleva un solo calculo general: un dia es feriado solo si lo es en las tres
           sedes. Los dias habiles de cada zona, con sus propios feriados, estan en cube.DimCalendar.
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimDates]
    @Forzar bit = 0          -- 1 = ejecuta a cualquier hora (el job sigue usando 0)
AS
BEGIN
    SET NOCOUNT ON
    SET DATEFORMAT dmy
    SET LANGUAGE SPANISH
    SET DATEFIRST 1;

    DECLARE @fi     date = '01/01/2020',
            @fi2    date = '01/01/2020',
            @ff     date = CAST(GETDATE() AS date),
            @fe     date = DATEFROMPARTS(YEAR(GETDATE()) + 1, 12, 31);

    IF DATEPART(HOUR, GETDATE()) < 6 OR @Forzar = 1
    BEGIN

        ------------------------------------------------------------------
        -- 1. Insert DimDates hasta hoy (sin cambios)
        ------------------------------------------------------------------
        WHILE @fi <= @ff
        BEGIN
            INSERT INTO dbo.DimDates (
                    [DateKey], [Date], [Year], [Month], [Day], [MonthKey], [MonthName], [MonthYearAbrv], [DayName],
                    [DayNameAbrv], [DayNameNumAbrv], [DateNameNumFull], [QuarterKey], [QuarterNameAbrv], [QuarterNameNumFull],
                    [FortNightkey], [FortNightName], Holiday)
            SELECT CONVERT(char(8), @fi, 112),
                   @fi,
                   YEAR(@fi),
                   MONTH(@fi),
                   DAY(@fi),
                   CONVERT(char(6), @fi, 112),
                   DATENAME(MONTH, @fi),
                   LEFT(DATENAME(MONTH, @fi), 3) + '-' + RIGHT(LTRIM(STR(YEAR(@fi))), 4),
                   DATENAME(DW, @fi),
                   LEFT(DATENAME(DW, @fi), 3),
                   LEFT(DATENAME(DW, @fi), 3) + ' ' + LTRIM(STR(DAY(@fi))),
                   LEFT(DATENAME(DW, @fi), 3) + ', ' + CONVERT(varchar(15), @fi, 106),
                   CAST(LTRIM(STR(YEAR(@fi))) + RIGHT('00' + LTRIM(STR(DATEPART(Q, @fi))), 2) AS int),
                   'TRI-' + LTRIM(STR(DATEPART(Q, @fi))),
                   'TRI-' + LTRIM(STR(DATEPART(Q, @fi))) + ', ' + RIGHT(LTRIM(STR(YEAR(@fi))), 2),
                   CASE WHEN DAY(@fi) < 15 THEN CONCAT(CONVERT(char(6), @fi, 112), '01') ELSE CONCAT(CONVERT(char(6), @fi, 112), '02') END,
                   CASE WHEN DAY(@fi) < 15 THEN 'QNA-1' ELSE 'QNA-2' END,
                   0
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DimDates x WHERE x.Date = @fi);

            SET @fi = DATEADD(DAY, 1, @fi);
        END

        ------------------------------------------------------------------
        -- 2. DimCalendar hasta fin del proximo año.
        --    CAMBIO: el domingo se marca solo al insertar la fecha, en las tres sedes.
        --    Se quitó el UPDATE de domingos sobre toda la tabla, para que
        --    lo que edites a mano en DimCalendar no se sobrescriba.
        ------------------------------------------------------------------
        WHILE @fi2 <= @fe
        BEGIN
            INSERT INTO dbo.DimCalendar (Date, FlHolidayChiclayo, FlHolidayJaen, FlHolidayPiura)
            SELECT @fi2, v.Sunday, v.Sunday, v.Sunday
            FROM (VALUES (CASE WHEN DATEPART(WEEKDAY, @fi2) = 7 THEN 1 ELSE 0 END)) v (Sunday)   -- DATEFIRST 1: domingo = 7
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DimCalendar x WHERE x.Date = @fi2);

            SET @fi2 = DATEADD(DAY, 1, @fi2);
        END

        UPDATE dbo.DimDates SET DayWeekNumber = DATEPART(WEEKDAY, Date);

        ------------------------------------------------------------------
        -- 3. CAMBIO: Holiday, WorkingDayKey, WorkingDayNum, NoWorkingDayNum
        --    y DaysLeftToEnd salen de DimCalendar en un solo UPDATE.
        --    Reemplaza los antiguos pasos 3, 4 y 5.
        --
        --    Holiday         = FlHoliday (1 solo si es feriado en las tres sedes)
        --    WorkingDayNum   = días hábiles del mes transcurridos hasta la fecha (inclusive);
        --                      un día no hábil toma el número del último día hábil
        --    NoWorkingDayNum = correlativo del día no hábil en el mes; 0 si es hábil
        --    DaysLeftToEnd   = días hábiles del mes completo - WorkingDayNum
        --    WorkingDayKey   = MonthKey + WorkingDayNum (sábado 5 y domingo 6 -> 20261205)
        ------------------------------------------------------------------
        ;WITH c0 AS (
            -- una fila por fecha; si hubiera duplicados, manda el 1
            SELECT Date,
                   FlHoliday = CASE WHEN MAX(FlHolidayChiclayo) = 1
                                     AND MAX(FlHolidayJaen) = 1
                                     AND MAX(FlHolidayPiura) = 1 THEN 1 ELSE 0 END
            FROM   dbo.DimCalendar
            GROUP BY Date
        ),
        cal AS (
            SELECT Date,
                   FlHoliday,
                   MonthKey      = CONVERT(char(6), Date, 112),
                   HabilesAcum   = SUM(CASE WHEN FlHoliday = 0 THEN 1 ELSE 0 END)
                                     OVER (PARTITION BY CONVERT(char(6), Date, 112)
                                           ORDER BY Date ROWS UNBOUNDED PRECEDING),
                   NoHabilesAcum = SUM(CASE WHEN FlHoliday = 1 THEN 1 ELSE 0 END)
                                     OVER (PARTITION BY CONVERT(char(6), Date, 112)
                                           ORDER BY Date ROWS UNBOUNDED PRECEDING),
                   TotalHabiles  = SUM(CASE WHEN FlHoliday = 0 THEN 1 ELSE 0 END)
                                     OVER (PARTITION BY CONVERT(char(6), Date, 112))
            FROM   c0
        )
        UPDATE d
        SET    d.Holiday         = c.FlHoliday,
               d.WorkingDayNum   = c.HabilesAcum,
               d.NoWorkingDayNum = CASE WHEN c.FlHoliday = 1 THEN c.NoHabilesAcum ELSE 0 END,
               d.DaysLeftToEnd   = c.TotalHabiles - c.HabilesAcum,
               d.WorkingDayKey   = CONCAT(c.MonthKey, RIGHT('00' + CAST(c.HabilesAcum AS varchar(2)), 2))
        FROM   dbo.DimDates d
        JOIN   cal c ON c.Date = d.Date;

        ------------------------------------------------------------------
        -- 4. Semanas (sin cambios)
        ------------------------------------------------------------------
        ;WITH cte AS (
            SELECT Date,
                   DATEADD(DAY, 1 - DATEPART(DW, Date), Date) AS Mon,
                   DATEADD(DAY, 6 - DATEPART(DW, Date), Date) AS Sat,
                   DATEADD(DAY, 1 - DATEPART(DW, DATEFROMPARTS(YEAR(Date), MONTH(Date), 1)),
                                    DATEFROMPARTS(YEAR(Date), MONTH(Date), 1)) AS Mon1
            FROM dbo.DimDates
        )
        UPDATE a
        SET    a.WeekKey         = DATEDIFF(DAY, b.Mon1, b.Mon) / 7 + 1,
               a.WeekNameNumFull = 'Lunes ' + CAST(DAY(b.Mon) AS varchar) + ' - Sábado ' + CAST(DAY(b.Sat) AS varchar),
               a.WeekDay         = 'Semana' + CAST(DATEDIFF(DAY, b.Mon1, b.Mon) / 7 + 1 AS varchar)
        FROM   dbo.DimDates a
        JOIN   cte b ON a.Date = b.Date;

    END
    ELSE
    BEGIN
        PRINT 'No se actualizó: corre antes de las 6 a. m. o ejecuta con @Forzar = 1';
    END

    SET NOCOUNT OFF
END
GO

