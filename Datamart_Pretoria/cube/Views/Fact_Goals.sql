/*==================================================================================================
  cube.Fact_Goals: vista del cubo tabular de Pretoria
  Muestra: La cuota del mes repartida por cartera, proveedor y clase: llaves de las dimensiones y la
           cuota de la fila (GoalxLine). Sin Period (sale de DimDates), fechas de carga, GoalTotal
           (cuota de la sede y proveedor, repetida en cada fila) ni SaleFactor (peso de la fila): no
           se pueden sumar.
           IdSalesForce = mes + cartera (misma formula que cube.DimSalesForce): jefe, supervisor,
           vendedor y cartera salen de la foto del mes. El equipo va dentro de cube.DimTeams: sin
           IdTeamGroup (la tabla si lo guarda).
  Lee de : dbo.Fact_Goals
  Llave  : una fila por mes, cartera, proveedor y clase
==================================================================================================*/
CREATE VIEW [cube].[Fact_Goals]
AS
SELECT
    f.DateKey,
    CONVERT(bigint, f.DateKey / 100 * 100 + 1) * 100000 + f.IdPortfolio AS IdSalesForce,
    f.IdTeam,
    f.IdTerritory,
    f.IdChannel,
    f.IdSupplier,
    f.IdClassification,
    f.GoalxLine
FROM dbo.Fact_Goals f;
GO
