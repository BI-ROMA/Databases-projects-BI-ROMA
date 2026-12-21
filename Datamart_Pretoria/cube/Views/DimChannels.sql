/*==================================================================================================
  cube.DimChannels: vista del cubo tabular de Pretoria
  Muestra: Los canales de venta.
  Lee de : dbo.DimChannels
  Llave  : IdChannel
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimChannels]
AS
SELECT
    c.IdChannel,
    c.ChannelCode,
    c.ChannelName,
    c.IsActive
FROM dbo.DimChannels c;
GO
