# Contexto del Proyecto: IndustrialSalesDB

## 1. Propósito y Contexto de Negocio
Base de datos relacional y suite de consultas analíticas en SQL para una distribuidora B2B de suministros y repuestos industriales. Resuelve el análisis comercial mediante métricas de ventas por período, cálculo exacto de ticket promedio y ranking de rentabilidad por producto.
- **Objetivo del repositorio:** Tercer proyecto de portafolio enfocado en modelado relacional (3NF), integridad referencial y SQL analítico avanzado (CTEs y funciones de ventana).
- **Idioma:** Todo el código SQL/JS, documentación, comentarios y mensajes de commit deben estar en **español**.

## 2. Arquitectura y Esquema Relacional (5 Tablas en 3NF)
- **Motor y Ejecución:** SQLite3 ejecutado mediante Node.js (`src/run_queries.js` genera y consulta `ventas_b2b.db`).
- **Archivos SQL (`sql/`):**
  - `sql/01_schema.sql`: Define las 5 tablas con llaves primarias/foráneas, restricciones `CHECK` (incluye formato ISO de fechas con `date(x) IS x`), `UNIQUE (venta_id, producto_id)` en el detalle e índices (`idx_ventas_fecha`, `idx_ventas_estado_fecha`, `idx_ventas_cliente`, `idx_productos_categoria`, `idx_detalle_producto`):
    1. `clientes` (`cliente_id`, `nombre_empresa`, `segmento`, `ciudad`, `fecha_registro`)
    2. `categorias` (`categoria_id`, `nombre_categoria`, `descripcion`)
    3. `productos` (`producto_id`, `sku`, `nombre_producto`, `categoria_id`, `costo_unitario`, `precio_unitario`)
    4. `ventas` (`venta_id`, `cliente_id`, `fecha_venta`, `canal_venta`, `estado`)
    5. `detalle_ventas` (`detalle_id`, `venta_id`, `producto_id`, `cantidad`, `precio_venta_aplicado`, `descuento_pct`)
  - `sql/02_seed.sql`: Carga categorías, catálogo técnico, clientes industriales y 14 órdenes (Octubre–Diciembre 2026), incluyendo descuentos y una orden `Cancelada` para validar filtros.
  - `sql/03_queries.sql`: Contiene las 3 consultas analíticas principales:
    1. Ventas por período mensual, margen bruto y crecimiento MoM (`LAG()`).
    2. Ticket promedio, mínimo y máximo por segmento industrial y canal de venta (agregando primero por `venta_id`).
    3. Ranking de productos por ingresos netos, utilidad bruta y participación porcentual (`RANK()` y `SUM() OVER ()`).

## 3. Reglas Estrictas de Desarrollo y SQL
1. **Integridad de Datos:** Mantener siempre `PRAGMA foreign_keys = ON;` al inicio de los scripts y conservar las restricciones `CHECK` (ej. `precio_unitario >= costo_unitario`).
2. **Reglas de Negocio en Reportes:** Toda consulta financiera o de métricas debe filtrar estrictamente `WHERE v.estado = 'Completada'` para excluir órdenes canceladas o pendientes, y aplicar los descuentos con `(1 - dv.descuento_pct / 100.0)`.
3. **Prevención de Fan-Out en Agregaciones:** Al calcular métricas a nivel de orden (como el ticket promedio), agrupar primero por `venta_id` en un CTE antes de promediar por segmento o canal.
4. **Control de Versiones:** No subir archivos `*.db` ni `node_modules/` (ignorados en `.gitignore`). Usar Conventional Commits en español (`feat:`, `docs:`, `fix:`).

## 4. Comandos Útiles
- Regenerar base de datos, validar integridad y ejecutar las 3 consultas analíticas: `npm start` (equivale a `node src/run_queries.js`)

## 5. Estado Actual y Roadmap
- [x] Modelo relacional de 5 tablas en 3NF con índices (`sql/01_schema.sql`).
- [x] Dataset B2B de prueba (`sql/02_seed.sql`), consultas analíticas con CTEs/Window Functions (`sql/03_queries.sql`) y ejecutor en Node.js (`src/run_queries.js`).
- [x] Redactar `README.md` profesional incluyendo el diagrama Entidad-Relación (Mermaid), explicación de cada consulta y resultados obtenidos.
- [ ] Subir el repositorio a GitHub y enlazarlo en el CV.