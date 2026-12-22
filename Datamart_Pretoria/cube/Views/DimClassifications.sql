/*==================================================================================================
  cube.DimClassifications: vista del cubo tabular de Pretoria
  Muestra: La clase del producto (ClassCode / ClassName, la clasificacion que tiene asignada) y sus
           niveles (Line > Category > Family > Content).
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
    c.Code_Line,
    c.Name_Line,
    c.Code_Category,
    c.Name_Category,
    c.Code_Family,
    c.Name_Family,
    c.Code_Content,
    c.Name_Content,
    c.IsActive
FROM dbo.DimClassifications c;
GO
