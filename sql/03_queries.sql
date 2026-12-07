-- ============================================================================
-- CONSULTA 1: Ventas por período (mensual), margen bruto y crecimiento MoM
-- Regla: solo órdenes 'Completada'; ingreso neto = cantidad * precio * (1 - desc%)
-- ============================================================================
WITH ventas_mensuales AS (
    SELECT
        strftime('%Y-%m', v.fecha_venta) AS periodo,
        COUNT(DISTINCT v.venta_id) AS total_ordenes,
        SUM(dv.cantidad) AS unidades_vendidas,
        ROUND(SUM(dv.cantidad * dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0)), 2) AS ingresos_netos,
        ROUND(SUM(dv.cantidad * (dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0) - p.costo_unitario)), 2) AS margen_bruto
    FROM ventas v
    INNER JOIN detalle_ventas dv ON v.venta_id = dv.venta_id
    INNER JOIN productos p ON dv.producto_id = p.producto_id
    WHERE v.estado = 'Completada'
    GROUP BY strftime('%Y-%m', v.fecha_venta)
)
SELECT
    periodo,
    total_ordenes,
    unidades_vendidas,
    ingresos_netos,
    margen_bruto,
    ROUND(margen_bruto * 100.0 / NULLIF(ingresos_netos, 0), 1) AS margen_pct,
    ROUND(
        (ingresos_netos - LAG(ingresos_netos) OVER w) * 100.0 /
        NULLIF(LAG(ingresos_netos) OVER w, 0), 1
    ) AS crecimiento_mom_pct,
    ROUND(SUM(ingresos_netos) OVER (ORDER BY periodo ROWS UNBOUNDED PRECEDING), 2) AS ingresos_acumulados
FROM ventas_mensuales
WINDOW w AS (ORDER BY periodo)
ORDER BY periodo;

-- ============================================================================
-- CONSULTA 2: Ticket promedio por segmento industrial y canal de venta
-- Anti fan-out: primero se totaliza cada orden (CTE) y luego se promedia,
-- así el ticket no se pondera por el número de líneas de cada orden.
-- ============================================================================
WITH totales_por_orden AS (
    SELECT
        v.venta_id,
        c.segmento,
        v.canal_venta,
        SUM(dv.cantidad * dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0)) AS monto_orden
    FROM ventas v
    INNER JOIN clientes c ON v.cliente_id = c.cliente_id
    INNER JOIN detalle_ventas dv ON v.venta_id = dv.venta_id
    WHERE v.estado = 'Completada'
    GROUP BY v.venta_id, c.segmento, v.canal_venta
)
SELECT
    segmento,
    canal_venta,
    COUNT(venta_id) AS ordenes_completadas,
    ROUND(AVG(monto_orden), 2) AS ticket_promedio,
    ROUND(MIN(monto_orden), 2) AS ticket_minimo,
    ROUND(MAX(monto_orden), 2) AS ticket_maximo
FROM totales_por_orden
GROUP BY segmento, canal_venta
ORDER BY ticket_promedio DESC;

-- ============================================================================
-- CONSULTA 3: Ranking de productos por ingresos y rentabilidad (Window Functions)
-- ============================================================================
WITH metricas_producto AS (
    SELECT
        p.sku,
        p.nombre_producto,
        cat.nombre_categoria AS categoria,
        SUM(dv.cantidad) AS unidades_vendidas,
        ROUND(SUM(dv.cantidad * dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0)), 2) AS ingresos_netos,
        ROUND(SUM(dv.cantidad * (dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0) - p.costo_unitario)), 2) AS utilidad_bruta
    FROM detalle_ventas dv
    INNER JOIN ventas v ON dv.venta_id = v.venta_id
    INNER JOIN productos p ON dv.producto_id = p.producto_id
    INNER JOIN categorias cat ON p.categoria_id = cat.categoria_id
    WHERE v.estado = 'Completada'
    GROUP BY p.producto_id, p.sku, p.nombre_producto, cat.nombre_categoria
)
SELECT
    RANK() OVER (ORDER BY ingresos_netos DESC) AS ranking,
    sku,
    nombre_producto,
    categoria,
    unidades_vendidas,
    ingresos_netos,
    utilidad_bruta,
    ROUND(utilidad_bruta * 100.0 / NULLIF(ingresos_netos, 0), 1) AS margen_pct,
    RANK() OVER (ORDER BY utilidad_bruta DESC) AS ranking_utilidad,
    ROUND(ingresos_netos * 100.0 / SUM(ingresos_netos) OVER (), 1) AS participacion_ingresos_pct,
    ROUND(SUM(ingresos_netos) OVER (ORDER BY ingresos_netos DESC ROWS UNBOUNDED PRECEDING) * 100.0
          / SUM(ingresos_netos) OVER (), 1) AS participacion_acumulada_pct
FROM metricas_producto
ORDER BY ranking;