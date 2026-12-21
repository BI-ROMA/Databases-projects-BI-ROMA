/*==================================================================================================
  cube.DimOptions: vista del cubo tabular de Pretoria
  Muestra: NO / SI. En el modelo se importa dos veces, como Roma: IsBonus e IsPromotion.
  Lee de : dbo.DimOptions
  Llave  : IdOption
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimOptions]
AS
SELECT
    o.IdOption,
    o.IsOption
FROM dbo.DimOptions o;
GO
