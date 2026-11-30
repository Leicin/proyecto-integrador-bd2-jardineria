/* ============================================================================
   ETAPAS 3 Y 4: TRANSFORMACIÓN Y CARGA EN DATA MART [jardineria_dm]
   ============================================================================ */
USE jardineria_dm;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* ------------------------------------------------------------------------
       A. POBLACIÓN DE DIM_TIEMPO (Rango dinámico cubriendo pedidos y entregas)
       ------------------------------------------------------------------------ */
    DECLARE @FechaInicio DATE = '2005-01-01';
    DECLARE @FechaFin DATE = '2012-12-31';

    ;WITH FechasCTE AS (
        SELECT @FechaInicio AS FechaActual
        UNION ALL
        SELECT DATEADD(DAY, 1, FechaActual)
        FROM FechasCTE
        WHERE FechaActual < @FechaFin
    )
    INSERT INTO Dim_Tiempo (SK_Tiempo, Fecha, Anio, Trimestre, Mes, Nombre_Mes, Dia, Dia_Semana, Es_Fin_Semana)
    SELECT
        CAST(CONVERT(VARCHAR(8), FechaActual, 112) AS INT) AS SK_Tiempo,
        FechaActual AS Fecha,
        YEAR(FechaActual) AS Anio,
        DATEPART(QUARTER, FechaActual) AS Trimestre,
        MONTH(FechaActual) AS Mes,
        DATENAME(MONTH, FechaActual) AS Nombre_Mes,
        DAY(FechaActual) AS Dia,
        DATENAME(WEEKDAY, FechaActual) AS Dia_Semana,
        CASE WHEN DATEPART(WEEKDAY, FechaActual) IN (1, 7) THEN 1 ELSE 0 END AS Es_Fin_Semana
    FROM FechasCTE
    WHERE NOT EXISTS (
        SELECT 1 FROM Dim_Tiempo dt WHERE dt.Fecha = FechasCTE.FechaActual
    )
    OPTION (MAXRECURSION 0);

    -- Fecha centinela para pedidos aún no entregados (fecha_entrega IS NULL)
    IF NOT EXISTS (SELECT 1 FROM Dim_Tiempo WHERE SK_Tiempo = 99991231)
    BEGIN
        INSERT INTO Dim_Tiempo (SK_Tiempo, Fecha, Anio, Trimestre, Mes, Nombre_Mes, Dia, Dia_Semana, Es_Fin_Semana)
        VALUES (99991231, '9999-12-31', 9999, 4, 12, 'NoEntregado', 31, 'N/A', 0);
    END

    /* ------------------------------------------------------------------------
       B. TRANSFORMACIÓN Y CARGA DE DIM_OFICINA
       ------------------------------------------------------------------------ */
    MERGE Dim_Oficina AS target
    USING (
        SELECT
            ID_oficina,
            LTRIM(RTRIM(Descripcion)) AS Codigo_Oficina,
            LTRIM(RTRIM(ciudad)) AS Ciudad,
            LTRIM(RTRIM(pais)) AS Pais,
            COALESCE(NULLIF(LTRIM(RTRIM(region)), ''), 'No especificada') AS Region,
            COALESCE(NULLIF(LTRIM(RTRIM(codigo_postal)), ''), 'N/A') AS Codigo_Postal
        FROM jardineria_staging.dbo.stg_oficina
    ) AS src
    ON target.ID_Oficina_NK = src.ID_oficina
    WHEN MATCHED THEN
        UPDATE SET
            target.Codigo_Oficina = src.Codigo_Oficina,
            target.Ciudad = src.Ciudad,
            target.Pais = src.Pais,
            target.Region = src.Region,
            target.Codigo_Postal = src.Codigo_Postal
    WHEN NOT MATCHED THEN
        INSERT (ID_Oficina_NK, Codigo_Oficina, Ciudad, Pais, Region, Codigo_Postal)
        VALUES (src.ID_oficina, src.Codigo_Oficina, src.Ciudad, src.Pais, src.Region, src.Codigo_Postal);

    /* ------------------------------------------------------------------------
       C. TRANSFORMACIÓN Y CARGA DE DIM_EMPLEADO
       ------------------------------------------------------------------------ */
    MERGE Dim_Empleado AS target
    USING (
        SELECT
            ID_empleado,
            LTRIM(RTRIM(
                CONCAT(
                    LTRIM(RTRIM(nombre)), ' ',
                    LTRIM(RTRIM(apellido1)),
                    CASE WHEN NULLIF(LTRIM(RTRIM(apellido2)), '') IS NOT NULL
                         THEN ' ' + LTRIM(RTRIM(apellido2)) ELSE '' END
                )
            )) AS Nombre_Completo,
            COALESCE(NULLIF(LTRIM(RTRIM(puesto)), ''), 'Sin puesto') AS Puesto,
            LOWER(LTRIM(RTRIM(email))) AS Email,
            ID_jefe AS ID_Jefe_NK
        FROM jardineria_staging.dbo.stg_empleado
    ) AS src
    ON target.ID_Empleado_NK = src.ID_empleado
    WHEN MATCHED THEN
        UPDATE SET
            target.Nombre_Completo = src.Nombre_Completo,
            target.Puesto = src.Puesto,
            target.Email = src.Email,
            target.ID_Jefe_NK = src.ID_Jefe_NK
    WHEN NOT MATCHED THEN
        INSERT (ID_Empleado_NK, Nombre_Completo, Puesto, Email, ID_Jefe_NK)
        VALUES (src.ID_empleado, src.Nombre_Completo, src.Puesto, src.Email, src.ID_Jefe_NK);

    /* ------------------------------------------------------------------------
       D. TRANSFORMACIÓN Y CARGA DE DIM_CLIENTE (Limpieza UTF-8 y nulos)
       ------------------------------------------------------------------------ */
    MERGE Dim_Cliente AS target
    USING (
        SELECT
            ID_cliente,
            REPLACE(REPLACE(LTRIM(RTRIM(nombre_cliente)), 'Ã§', 'ç'), 'Ã¨', 'è') AS Nombre_Cliente,
            COALESCE(
                NULLIF(LTRIM(RTRIM(
                    CONCAT(
                        REPLACE(REPLACE(COALESCE(nombre_contacto, ''), 'Ã§', 'ç'), 'Ã¨', 'è'), ' ',
                        REPLACE(REPLACE(COALESCE(apellido_contacto, ''), 'Ã§', 'ç'), 'Ã¨', 'è')
                    )
                )), ''),
                'Sin contacto'
            ) AS Contacto_Completo,
            COALESCE(NULLIF(LTRIM(RTRIM(ciudad)), ''), 'No especificada') AS Ciudad,
            COALESCE(NULLIF(LTRIM(RTRIM(region)), ''), 'No especificada') AS Region,
            COALESCE(NULLIF(LTRIM(RTRIM(pais)), ''), 'No especificado') AS Pais,
            COALESCE(limite_credito, 0.00) AS Limite_Credito
        FROM jardineria_staging.dbo.stg_cliente
    ) AS src
    ON target.ID_Cliente_NK = src.ID_cliente
    WHEN MATCHED THEN
        UPDATE SET
            target.Nombre_Cliente = src.Nombre_Cliente,
            target.Contacto_Completo = src.Contacto_Completo,
            target.Ciudad = src.Ciudad,
            target.Region = src.Region,
            target.Pais = src.Pais,
            target.Limite_Credito = src.Limite_Credito
    WHEN NOT MATCHED THEN
        INSERT (ID_Cliente_NK, Nombre_Cliente, Contacto_Completo, Ciudad, Region, Pais, Limite_Credito)
        VALUES (src.ID_cliente, src.Nombre_Cliente, src.Contacto_Completo, src.Ciudad, src.Region, src.Pais, src.Limite_Credito);

    /* ------------------------------------------------------------------------
       E. TRANSFORMACIÓN Y CARGA DE DIM_PRODUCTO (Enriquecimiento con categoría)
       ------------------------------------------------------------------------ */
    MERGE Dim_Producto AS target
    USING (
        SELECT
            p.ID_producto,
            LTRIM(RTRIM(p.CodigoProducto)) AS Codigo_Producto,
            REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(p.nombre)), 'Âª', 'ª'), 'DECÃ“', 'DECÓ'), 'Â‘', '‘') AS Nombre_Producto,
            COALESCE(LTRIM(RTRIM(c.Desc_Categoria)), 'Sin categoría') AS Categoria,
            COALESCE(NULLIF(LTRIM(RTRIM(p.proveedor)), ''), 'Sin proveedor') AS Proveedor,
            COALESCE(NULLIF(LTRIM(RTRIM(p.dimensiones)), ''), 'No especificada') AS Dimensiones,
            COALESCE(p.precio_venta, 0.00) AS Precio_Venta_Catalogo,
            COALESCE(p.precio_proveedor, 0.00) AS Precio_Proveedor
        FROM jardineria_staging.dbo.stg_producto p
        LEFT JOIN jardineria_staging.dbo.stg_categoria_producto c
            ON p.Categoria = c.Id_Categoria
    ) AS src
    ON target.ID_Producto_NK = src.ID_producto
    WHEN MATCHED THEN
        UPDATE SET
            target.Codigo_Producto = src.Codigo_Producto,
            target.Nombre_Producto = src.Nombre_Producto,
            target.Categoria = src.Categoria,
            target.Proveedor = src.Proveedor,
            target.Dimensiones = src.Dimensiones,
            target.Precio_Venta_Catalogo = src.Precio_Venta_Catalogo,
            target.Precio_Proveedor = src.Precio_Proveedor
    WHEN NOT MATCHED THEN
        INSERT (ID_Producto_NK, Codigo_Producto, Nombre_Producto, Categoria, Proveedor, Dimensiones, Precio_Venta_Catalogo, Precio_Proveedor)
        VALUES (src.ID_producto, src.Codigo_Producto, src.Nombre_Producto, src.Categoria, src.Proveedor, src.Dimensiones, src.Precio_Venta_Catalogo, src.Precio_Proveedor);

    /* ------------------------------------------------------------------------
       F. TRANSFORMACIÓN Y CARGA DE FACT_VENTAS_PEDIDO (Deduplicada + Métricas)
       ------------------------------------------------------------------------ */

    -- 1. Filas centinela (-1) para evitar error Msg 547 en llaves foráneas
    SET IDENTITY_INSERT Dim_Oficina ON;
    IF NOT EXISTS (SELECT 1 FROM Dim_Oficina WHERE SK_Oficina = -1)
    BEGIN
        INSERT INTO Dim_Oficina (SK_Oficina, ID_Oficina_NK, Codigo_Oficina, Ciudad, Pais, Region, Codigo_Postal)
        VALUES (-1, -1, 'N/A', 'No especificada', 'No especificado', 'No especificada', 'N/A');
    END
    SET IDENTITY_INSERT Dim_Oficina OFF;

    SET IDENTITY_INSERT Dim_Empleado ON;
    IF NOT EXISTS (SELECT 1 FROM Dim_Empleado WHERE SK_Empleado = -1)
    BEGIN
        INSERT INTO Dim_Empleado (SK_Empleado, ID_Empleado_NK, Nombre_Completo, Puesto, Email, ID_Jefe_NK)
        VALUES (-1, -1, 'Sin asignar', 'Sin puesto', 'sin.asignar@jardineria.local', NULL);
    END
    SET IDENTITY_INSERT Dim_Empleado OFF;

    -- 2. Carga limpia y deduplicada en la tabla de hechos
    TRUNCATE TABLE Fact_Ventas_Pedido;

    ;WITH DetalleDeduplicado AS (
        SELECT
            dp.ID_detalle_pedido,
            dp.ID_pedido,
            dp.ID_producto,
            dp.cantidad,
            dp.precio_unidad,
            dp.numero_linea,
            ROW_NUMBER() OVER (
                PARTITION BY dp.ID_pedido, dp.ID_producto, dp.numero_linea
                ORDER BY dp.ID_detalle_pedido ASC
            ) AS rn
        FROM jardineria_staging.dbo.stg_detalle_pedido dp
    ),
    DatosTransformados AS (
        SELECT
            dd.ID_detalle_pedido,
            dd.ID_pedido,
            dd.numero_linea,
            CAST(CONVERT(VARCHAR(8), p.fecha_pedido, 112) AS INT) AS SK_Tiempo_Pedido,
            CASE
                WHEN p.fecha_entrega IS NULL THEN 99991231
                ELSE CAST(CONVERT(VARCHAR(8), p.fecha_entrega, 112) AS INT)
            END AS SK_Tiempo_Entrega,
            dc.SK_Cliente,
            dpr.SK_Producto,
            COALESCE(de.SK_Empleado, -1) AS SK_Empleado,
            COALESCE(dof.SK_Oficina, -1) AS SK_Oficina,
            UPPER(LTRIM(RTRIM(p.estado))) AS Estado_Pedido,
            dd.cantidad AS Cantidad,
            dd.precio_unidad AS Precio_Unidad,
            CAST(dd.cantidad * dd.precio_unidad AS NUMERIC(15,2)) AS Subtotal_Linea,
            CAST(dd.cantidad * dpr.Precio_Proveedor AS NUMERIC(15,2)) AS Costo_Proveedor_Linea,
            CAST((dd.cantidad * dd.precio_unidad) - (dd.cantidad * dpr.Precio_Proveedor) AS NUMERIC(15,2)) AS Margen_Bruto_Linea,
            CASE
                WHEN p.fecha_entrega IS NOT NULL THEN DATEDIFF(DAY, p.fecha_esperada, p.fecha_entrega)
                ELSE NULL
            END AS Dias_Diferencia_Entrega
        FROM DetalleDeduplicado dd
        INNER JOIN jardineria_staging.dbo.stg_pedido p
            ON dd.ID_pedido = p.ID_pedido
        INNER JOIN Dim_Cliente dc
            ON p.ID_cliente = dc.ID_Cliente_NK
        INNER JOIN Dim_Producto dpr
            ON dd.ID_producto = dpr.ID_Producto_NK
        LEFT JOIN jardineria_staging.dbo.stg_cliente sc
            ON p.ID_cliente = sc.ID_cliente
        LEFT JOIN Dim_Empleado de
            ON sc.ID_empleado_rep_ventas = de.ID_Empleado_NK
        LEFT JOIN jardineria_staging.dbo.stg_empleado se
            ON sc.ID_empleado_rep_ventas = se.ID_empleado
        LEFT JOIN Dim_Oficina dof
            ON se.ID_oficina = dof.ID_Oficina_NK
        WHERE dd.rn = 1
    )
    INSERT INTO Fact_Ventas_Pedido (
        ID_Detalle_Pedido_NK, ID_Pedido_NK, Numero_Linea,
        SK_Tiempo_Pedido, SK_Tiempo_Entrega, SK_Cliente, SK_Producto, SK_Empleado, SK_Oficina,
        Estado_Pedido, Cantidad, Precio_Unidad, Subtotal_Linea, Costo_Proveedor_Linea,
        Margen_Bruto_Linea, Dias_Diferencia_Entrega
    )
    SELECT
        ID_detalle_pedido, ID_pedido, numero_linea,
        SK_Tiempo_Pedido, SK_Tiempo_Entrega, SK_Cliente, SK_Producto, SK_Empleado, SK_Oficina,
        Estado_Pedido, Cantidad, Precio_Unidad, Subtotal_Linea, Costo_Proveedor_Linea,
        Margen_Bruto_Linea, Dias_Diferencia_Entrega
    FROM DatosTransformados;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* ============================================================================
   VERIFICACIÓN FINAL EN EL DATA MART
   ============================================================================ */
SELECT 'Dim_Tiempo' AS Tabla, COUNT(*) AS Total_Filas FROM Dim_Tiempo
UNION ALL SELECT 'Dim_Oficina', COUNT(*) FROM Dim_Oficina
UNION ALL SELECT 'Dim_Empleado', COUNT(*) FROM Dim_Empleado
UNION ALL SELECT 'Dim_Cliente', COUNT(*) FROM Dim_Cliente
UNION ALL SELECT 'Dim_Producto', COUNT(*) FROM Dim_Producto
UNION ALL SELECT 'Fact_Ventas_Pedido', COUNT(*) FROM Fact_Ventas_Pedido;

-- Consulta analítica de prueba (Modelo Estrella en acción)
SELECT TOP 10
    dp.Categoria,
    dof.Pais,
    SUM(fv.Subtotal_Linea) AS Ventas_Totales,
    SUM(fv.Margen_Bruto_Linea) AS Margen_Bruto_Total,
    AVG(CAST(fv.Dias_Diferencia_Entrega AS FLOAT)) AS Promedio_Dias_Diferencia_Entrega
FROM Fact_Ventas_Pedido fv
INNER JOIN Dim_Producto dp ON fv.SK_Producto = dp.SK_Producto
INNER JOIN Dim_Oficina dof ON fv.SK_Oficina = dof.SK_Oficina
GROUP BY dp.Categoria, dof.Pais
ORDER BY Ventas_Totales DESC;
GO