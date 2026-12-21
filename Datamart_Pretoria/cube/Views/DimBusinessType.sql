/*==================================================================================================
  cube.DimBusinessType: vista del cubo tabular de Pretoria
  Muestra: El giro y el subgiro del cliente.
  Lee de : dbo.DimBusinessType
  Llave  : IdBusinessType
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimBusinessType]
AS
SELECT
    b.IdBusinessType,
    b.BusinessTypeCode,
    b.BusinessTypeName,
    b.SubBusinessTypeCode,
    b.SubBusinessTypeName,
    b.SubBusinessTypeName2,
    b.IsActive
FROM dbo.DimBusinessType b;
GO
