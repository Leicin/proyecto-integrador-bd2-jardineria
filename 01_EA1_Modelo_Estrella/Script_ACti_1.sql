-- ============================================================================
-- EVIDENCIA DE APRENDIZAJE 1: MODELO ESTRELLA - BASE DE DATOS JARDINERÍA
-- Motor: SQL Server
-- ============================================================================
DROP DATABASE IF EXISTS DM_Jardineria;
GO
CREATE DATABASE DM_Jardineria;
GO
USE DM_Jardineria;
GO

-- 1. DIMENSIÓN PRODUCTO (Origen: jardineria.dbo.producto)
CREATE TABLE Dim_Producto (
    sk_producto INT IDENTITY(1,1) PRIMARY KEY,
    id_producto_nk INT NOT NULL,
    codigo_producto VARCHAR(15) NOT NULL,
    nombre_producto VARCHAR(70) NOT NULL,
    proveedor VARCHAR(50) NULL,
    dimensiones VARCHAR(25) NULL,
    precio_venta NUMERIC(15,2) NOT NULL,
    precio_proveedor NUMERIC(15,2) NULL,
    cantidad_en_stock SMALLINT NOT NULL
);

-- 2. DIMENSIÓN CATEGORÍA (Origen: jardineria.dbo.Categoria_producto)
CREATE TABLE Dim_Categoria (
    sk_categoria INT IDENTITY(1,1) PRIMARY KEY,
    id_categoria_nk INT NOT NULL,
    nombre_categoria VARCHAR(50) NOT NULL,
    descripcion_texto VARCHAR(MAX) NULL
);

-- 3. DIMENSIÓN TIEMPO (Origen: jardineria.dbo.pedido.fecha_pedido)
CREATE TABLE Dim_Tiempo (
    sk_tiempo INT PRIMARY KEY, -- Formato YYYYMMDD
    fecha DATE NOT NULL,
    anio INT NOT NULL,
    trimestre TINYINT NOT NULL,
    mes TINYINT NOT NULL,
    nombre_mes VARCHAR(20) NOT NULL,
    dia TINYINT NOT NULL
);

-- 4. TABLA DE HECHOS VENTAS (Origen: detalle_pedido + pedido + producto)
CREATE TABLE Fact_Ventas (
    sk_venta INT IDENTITY(1,1) PRIMARY KEY,
    sk_producto INT NOT NULL,
    sk_categoria INT NOT NULL,
    sk_tiempo INT NOT NULL,
    id_pedido_dd INT NOT NULL,
    id_detalle_pedido_dd INT NOT NULL,
    estado_pedido VARCHAR(15) NOT NULL,
    cantidad INT NOT NULL,
    precio_unidad NUMERIC(15,2) NOT NULL,
    total_venta NUMERIC(15,2) NOT NULL,
    CONSTRAINT FK_FactVentas_Producto FOREIGN KEY (sk_producto) REFERENCES Dim_Producto(sk_producto),
    CONSTRAINT FK_FactVentas_Categoria FOREIGN KEY (sk_categoria) REFERENCES Dim_Categoria(sk_categoria),
    CONSTRAINT FK_FactVentas_Tiempo FOREIGN KEY (sk_tiempo) REFERENCES Dim_Tiempo(sk_tiempo)
);
GO

-- ============================================================================
-- POBLADO DEL MODELO ESTRELLA DESDE LA BD TRANSACCIONAL JARDINERIA
-- ============================================================================
INSERT INTO Dim_Categoria (id_categoria_nk, nombre_categoria, descripcion_texto)
SELECT Id_Categoria, Desc_Categoria, CAST(descripcion_texto AS VARCHAR(MAX))
FROM jardineria.dbo.Categoria_producto;

INSERT INTO Dim_Producto (id_producto_nk, codigo_producto, nombre_producto, proveedor, dimensiones, precio_venta, precio_proveedor, cantidad_en_stock)
SELECT ID_producto, CodigoProducto, nombre, proveedor, dimensiones, precio_venta, precio_proveedor, cantidad_en_stock
FROM jardineria.dbo.producto;

SET LANGUAGE Spanish;
INSERT INTO Dim_Tiempo (sk_tiempo, fecha, anio, trimestre, mes, nombre_mes, dia)
SELECT DISTINCT
    CONVERT(INT, FORMAT(fecha_pedido, 'yyyyMMdd')) AS sk_tiempo,
    fecha_pedido,
    YEAR(fecha_pedido),
    DATEPART(QUARTER, fecha_pedido),
    MONTH(fecha_pedido),
    DATENAME(MONTH, fecha_pedido),
    DAY(fecha_pedido)
FROM jardineria.dbo.pedido;

INSERT INTO Fact_Ventas (sk_producto, sk_categoria, sk_tiempo, id_pedido_dd, id_detalle_pedido_dd, estado_pedido, cantidad, precio_unidad, total_venta)
SELECT
    dp.sk_producto,
    dc.sk_categoria,
    dt.sk_tiempo,
    p.ID_pedido,
    det.ID_detalle_pedido,
    p.estado,
    det.cantidad,
    det.precio_unidad,
    (det.cantidad * det.precio_unidad) AS total_venta
FROM jardineria.dbo.detalle_pedido det
INNER JOIN jardineria.dbo.pedido p ON det.ID_pedido = p.ID_pedido
INNER JOIN jardineria.dbo.producto prod ON det.ID_producto = prod.ID_producto
INNER JOIN Dim_Producto dp ON prod.ID_producto = dp.id_producto_nk
INNER JOIN Dim_Categoria dc ON prod.Categoria = dc.id_categoria_nk
INNER JOIN Dim_Tiempo dt ON CONVERT(INT, FORMAT(p.fecha_pedido, 'yyyyMMdd')) = dt.sk_tiempo;
GO

-- ============================================================================
-- CONSULTAS DE NEGOCIO PARA RESPONDER LAS 3 PREGUNTAS DEL OBJETIVO
-- ============================================================================

-- PREGUNTA 1: Producto más vendido (por unidades e ingresos)
SELECT TOP 5
    dp.codigo_producto,
    dp.nombre_producto,
    SUM(fv.cantidad) AS Total_Unidades_Vendidas,
    SUM(fv.total_venta) AS Total_Ingresos
FROM Fact_Ventas fv
INNER JOIN Dim_Producto dp ON fv.sk_producto = dp.sk_producto
GROUP BY dp.codigo_producto, dp.nombre_producto
ORDER BY Total_Unidades_Vendidas DESC;

-- PREGUNTA 2: Categoría con más productos en catálogo
SELECT
    c.Desc_Categoria AS Categoria,
    COUNT(p.ID_producto) AS Cantidad_Productos
FROM jardineria.dbo.Categoria_producto c
LEFT JOIN jardineria.dbo.producto p ON c.Id_Categoria = p.Categoria
GROUP BY c.Desc_Categoria
ORDER BY Cantidad_Productos DESC;

-- PREGUNTA 3: Año con más ventas
SELECT
    dt.anio AS Anio,
    COUNT(DISTINCT fv.id_pedido_dd) AS Total_Pedidos,
    SUM(fv.cantidad) AS Total_Unidades,
    SUM(fv.total_venta) AS Ventas_Totales
FROM Fact_Ventas fv
INNER JOIN Dim_Tiempo dt ON fv.sk_tiempo = dt.sk_tiempo
GROUP BY dt.anio
ORDER BY Ventas_Totales DESC;