CREATE procedure [Alicorp].[sp_Extractor_Products]
as


BEGIN
   


    drop table if exists #Extractor_Products, #MaterialesDist

	SELECT DISTINCT COD_MATERIAL_DIST
	INTO #MaterialesDist
	FROM (
		SELECT COD_MATERIAL_DIST FROM [Alicorp].Extractor_Sale
		UNION
		SELECT COD_MATERIAL_DIST FROM [Alicorp].Extractor_Stock
	) AS Materiales;




    select 
        FECHA_ENVIO = convert(varchar(10), getdate(), 103),
        COD_MATERIAL_DIST = a.ProductCode,
        MATERIAL_DIST = a.ProductName,
        COD_CATEGORIA_DIST = b.CategoryCode,
        CATEGORIA_DIST = b.CategoryName ,
        COD_PRESENTACION = 'SIN ASIGNAR',
        PRESENTACION_DIST = 'SIN ASIGNAR',
        COD_MARCA_DIST = isnull(a.Code_Brand, 'M000000'),
        MARCA_DIST = isnull(a.Name_Brand, 'OTROS'),
        COD_MATERIAL_PROVEEDOR = c.SupplierCode,
        MATERIAL_PROVEEDOR = c.SupplierName,
        COD_EAN_MATERIAL_PROVEEDOR = 'SIN ASIGNAR',
        COD_LINEA_DIST = 'SIN ASIGNAR',
        LINEA_DIST ='SIN ASIGNAR',
        ESTADO_MATERIAL_DIST ='ACTIVO' 
    into #Extractor_Products
    from BI.Datamart_Roma.dbo.DimProducts a
    inner join BI.Datamart_Roma.dbo.DimCategories b on a.IdCategory = b.IdCategory
    inner join BI.Datamart_Roma.dbo.DimSuppliers c on a.IdSupplier = c.IdSupplier
    where exists (select * from #MaterialesDist dt where a.ProductCode = dt.COD_MATERIAL_DIST)



    delete from [Alicorp].Extractor_Products

    insert into [Alicorp].Extractor_Products
    select 
       'FECHA_ENVIO'
      ,'COD_MATERIAL_DIST'
      ,'MATERIAL_DIST'
      ,'COD_CATEGORIA_DIST'
      ,'CATEGORIA_DIST'
      ,'COD_PRESENTACION'
      ,'PRESENTACION_DIST'
      ,'COD_MARCA_DIST'
      ,'MARCA_DIST'
      ,'COD_MATERIAL_PROVEEDOR'
      ,'MATERIAL_PROVEEDOR'
      ,'COD_EAN_MATERIAL_PROVEEDOR'
      ,'COD_LINEA_DIST'
      ,'LINEA_DIST'
      ,'ESTADO_MATERIAL_DIST'

    insert into [Alicorp].Extractor_Products
    select * from #Extractor_Products


END

GO

