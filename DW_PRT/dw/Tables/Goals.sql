/*==================================================================================================
  dw.Goals: cuotas de venta por periodo, sede y proveedor
  Origen : archivo de cuotas del area comercial (p. ej. cuotas_pretoria.xlsx, hoja CUOTA), cargado a
           mano por un script. No viene de Goal.
  Reglas : - SourceCode = codigo del proveedor en el archivo (ALI, SAN...); SupplierCode = su codigo en
             Goal (PM0000001...), cruzado por nombre al cargar. Varios codigos del archivo pueden ir al
             mismo proveedor de Goal.
           - BranchCode = sede (DimBranches.BranchCode: CHI, JAE, PIU).
           - ClassCode = NULL: la cuota es de todas las clases del proveedor. Con valor (la clase, nivel 1:
             ClassCode de DimClassifications), solo de esa clase; p. ej. Nestle AL y Purina MA.
           - Datamart_Pretoria.dbo.sp_Update_Fact_Goals la reparte en Fact_Goals.
==================================================================================================*/
CREATE TABLE [dw].[Goals] (
    [Period]       CHAR (6)        NOT NULL,
    [SourceCode]   VARCHAR (10)    NOT NULL,
    [BranchCode]   VARCHAR (10)    NOT NULL,
    [SupplierCode] VARCHAR (20)    NOT NULL,
    [ClassCode]    VARCHAR (10)    NULL,
    [GoalTotal]    NUMERIC (19, 6) NOT NULL,
    [CreateDate]   DATETIME        NULL,
    [UpdateDate]   DATETIME        NULL,
    CONSTRAINT [PK_Goals] PRIMARY KEY CLUSTERED ([Period] ASC, [SourceCode] ASC, [BranchCode] ASC)
);
GO
