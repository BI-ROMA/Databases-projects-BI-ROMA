/*==================================================================================================
  cube.DimDates: vista del cubo tabular de Pretoria
  Muestra: El calendario, con todas sus columnas.
  Lee de : dbo.DimDates
  Llave  : DateKey (un dia por fila)
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimDates]
AS
SELECT
    d.DateKey,
    d.[Date],
    d.[Year],
    d.[Month],
    d.[Day],
    d.MonthKey,
    d.[MonthName],
    d.MonthYearAbrv,
    d.DayWeekNumber,
    d.[DayName],
    d.DayNameAbrv,
    d.DayNameNumAbrv,
    d.DateNameNumFull,
    d.WeekKey,
    d.WeekNameNumFull,
    d.[WeekDay],
    d.QuarterKey,
    d.QuarterNameAbrv,
    d.QuarterNameNumFull,
    d.FortNightKey,
    d.FortNightName,
    d.WorkingDayKey,
    d.WorkingDayNum,
    d.NoWorkingDayNum,
    d.DaysLeftToEnd,
    d.Holiday
FROM dbo.DimDates d;
GO
