/*==================================================================================================
  cube.DimClassifications: vista del cubo tabular de Pretoria
  Muestra: La clasificacion del producto con sus 4 niveles de Goal, en jerarquia
           clase > familia > subfamilia > linea. La linea (nivel 4) es la clasificacion que tiene
           asignada el producto.
  Lee de : dbo.DimClassifications
  Llave  : IdClassification
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimClassifications]
AS
SELECT
    c.IdClassification,
    c.ClassCode,
    c.ClassName,
    c.FamilyCode,
    c.FamilyName,
    c.SubfamilyCode,
    c.SubfamilyName,
    c.LineCode,
    c.LineName,
    c.IsActive
FROM dbo.DimClassifications c;
GO