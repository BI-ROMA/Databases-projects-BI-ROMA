/*==================================================================================================
  cube.DimPortfolios: vista del cubo tabular de Pretoria
  Muestra: Las carteras.
  Lee de : dbo.DimPortfolios
  Llave  : IdPortfolio
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimPortfolios]
AS
SELECT
    p.IdPortfolio,
    p.PortfolioCode,
    p.IsActive
FROM dbo.DimPortfolios p;
GO
