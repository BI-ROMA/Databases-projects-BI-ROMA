/*==================================================================================================
  cube.DimHistoryPortfolios: vista del cubo tabular de Pretoria
  Muestra: La foto mensual de las carteras: que vendedor, mesa, canal, supervisor y jefe de venta
           tenia cada una en el mes. Sirve para trazar las carteras y sus vendedores por mes junto a
           las ventas. En el modelo funciona como un hecho sin medidas.
  Lee de : dbo.DimHistoryPortfolios, dbo.DimTeams
  Llave  : DateKey + IdPortfolio (una fila por cartera y mes). DateKey = primer dia del mes.
  Reglas : IdTeamGroup e IdTerritory salen de la mesa, como en los hechos, para que los mismos
           filtros del modelo sirvan aqui. Sin Period (sale de DimDates) ni fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimHistoryPortfolios]
AS
SELECT
    h.DateKey,
    h.IdPortfolio,
    h.IdSeller,
    h.IdTeam,
    t.IdTeamGroup,
    t.IdTerritory,
    h.IdChannel,
    h.IdSupervisor,
    h.IdSalesHead,
    h.IsActive
FROM dbo.DimHistoryPortfolios h
INNER JOIN dbo.DimTeams t
    ON t.IdTeam = h.IdTeam;
GO
