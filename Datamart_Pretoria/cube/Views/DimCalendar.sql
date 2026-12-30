/*==================================================================================================
  cube.DimCalendar: vista del cubo tabular de Pretoria
  Muestra: Los dias habiles de cada zona: una fila por dia y territorio. cube.DimDates lleva un solo
           calculo general (un dia es feriado solo si lo es en las tres zonas); aqui cada zona usa los
           suyos. WorkingDayNum = dias habiles del mes hasta ese dia, incluido; DaysLeftToEnd = los que
           faltan para terminar el mes.
  Lee de : dbo.DimCalendar, dbo.DimTerritories, dbo.DimBranches, dbo.DimDates
  Llave  : DateKey + IdTerritory (se relaciona con cube.DimDates y con cube.DimTerritories)
  Reglas : solo los dias de dbo.DimDates (hasta hoy). La fila 0 y una sede sin columna propia en
           dbo.DimCalendar usan el calculo general. Los feriados se marcan a mano en dbo.DimCalendar.
==================================================================================================*/
CREATE VIEW [cube].[DimCalendar]
AS
WITH c AS (
    SELECT
        t.IdTerritory,
        k.[Date],
        h.Holiday,
        SUM(1 - h.Holiday) OVER (PARTITION BY t.IdTerritory, YEAR(k.[Date]), MONTH(k.[Date])
                                 ORDER BY k.[Date] ROWS UNBOUNDED PRECEDING) AS WorkingDayNum,
        SUM(1 - h.Holiday) OVER (PARTITION BY t.IdTerritory, YEAR(k.[Date]), MONTH(k.[Date])) AS WorkingDays
    FROM dbo.DimCalendar k
    CROSS JOIN dbo.DimTerritories t
    INNER JOIN dbo.DimBranches b
        ON b.IdBranch = t.IdBranch
    CROSS APPLY (   -- el feriado de la zona
        SELECT CASE b.BranchCode
                   WHEN 'CHI' THEN k.FlHolidayChiclayo
                   WHEN 'JAE' THEN k.FlHolidayJaen
                   WHEN 'PIU' THEN k.FlHolidayPiura
                   ELSE IIF(k.FlHolidayChiclayo + k.FlHolidayJaen + k.FlHolidayPiura = 3, 1, 0)
               END AS Holiday
    ) h
)
SELECT
    d.DateKey,
    c.IdTerritory,
    CONVERT(bit, c.Holiday) AS Holiday,
    c.WorkingDayNum,
    c.WorkingDays - c.WorkingDayNum AS DaysLeftToEnd
FROM c
INNER JOIN dbo.DimDates d
    ON d.[Date] = c.[Date];
GO
