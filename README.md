# IndustrialSalesDB

Base de datos relacional y suite de consultas analíticas en SQL para una **distribuidora B2B de suministros y repuestos industriales** (automatización, neumática, potencia eléctrica y seguridad industrial).

El proyecto responde a tres preguntas de negocio habituales en un área comercial:

1. **¿Cómo evolucionan las ventas y el margen mes a mes?**
2. **¿Cuál es el ticket promedio por segmento de cliente y canal de venta?**
3. **¿Qué productos generan más ingresos y utilidad, y cuánto pesa cada uno en la facturación?**

![SQLite](https://img.shields.io/badge/SQLite-3-003B57?logo=sqlite&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-%3E%3D18-339933?logo=node.js&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-CTEs%20%7C%20Window%20Functions-4479A1)

---

## Contenido

- [Tecnologías y conceptos aplicados](#tecnologías-y-conceptos-aplicados)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Cómo ejecutarlo](#cómo-ejecutarlo)
- [Modelo de datos](#modelo-de-datos)
- [Reglas de negocio](#reglas-de-negocio)
- [Consultas analíticas y resultados](#consultas-analíticas-y-resultados)
- [Hallazgos principales](#hallazgos-principales)
- [Licencia](#licencia)

---

## Tecnologías y conceptos aplicados

| Área | Detalle |
|------|---------|
| Motor | SQLite 3 (ejecutado desde Node.js con el paquete `sqlite3`) |
| Modelado | 5 tablas en **Tercera Forma Normal (3NF)**, llaves primarias y foráneas |
| Integridad | `PRAGMA foreign_keys = ON`, restricciones `CHECK`, `UNIQUE`, `ON DELETE CASCADE` |
| Rendimiento | Índices sobre fecha, estado, cliente, categoría y producto |
| SQL analítico | CTEs (`WITH`), `LAG()`, `RANK()`, `SUM() OVER ()`, totales acumulados, cláusula `WINDOW` |
| Calidad | Carga en transacción, `PRAGMA foreign_key_check` e `integrity_check` antes de consultar |

## Estructura del repositorio

```
IndustrialSalesDB/
├── sql/
│   ├── 01_schema.sql    # DDL: tablas, restricciones e índices
│   ├── 02_seed.sql      # Datos de prueba: catálogo, clientes y 14 órdenes (oct–dic 2026)
│   └── 03_queries.sql   # Las 3 consultas analíticas
├── src/
│   └── run_queries.js   # Regenera la base, valida integridad y ejecuta las consultas
├── package.json
└── README.md
```

## Cómo ejecutarlo

**Requisitos:** Node.js 18 o superior.

```bash
git clone https://github.com/kevvm/IndustrialSalesDB.git
cd IndustrialSalesDB
npm install
npm start          # equivale a: node src/run_queries.js
```

El script:

1. Elimina y vuelve a crear `ventas_b2b.db` (el archivo no se versiona).
2. Ejecuta `01_schema.sql` y `02_seed.sql` dentro de una transacción.
3. Verifica la integridad referencial y física de la base.
4. Ejecuta cada consulta de `03_queries.sql` y muestra los resultados en tablas de consola.

> Los archivos `.sql` también se pueden abrir y ejecutar directamente en cualquier cliente SQLite (DB Browser for SQLite, DBeaver, la CLI `sqlite3`, etc.).

---

## Modelo de datos

```mermaid
erDiagram
    CLIENTES ||--o{ VENTAS : "realiza"
    VENTAS ||--|{ DETALLE_VENTAS : "contiene"
    PRODUCTOS ||--o{ DETALLE_VENTAS : "aparece en"
    CATEGORIAS ||--o{ PRODUCTOS : "agrupa"

    CLIENTES {
        INTEGER cliente_id PK
        TEXT nombre_empresa
        TEXT segmento "Manufactura | Alimentos y Bebidas | Textil | Logística"
        TEXT ciudad
        DATE fecha_registro
    }
    CATEGORIAS {
        INTEGER categoria_id PK
        TEXT nombre_categoria UK
        TEXT descripcion
    }
    PRODUCTOS {
        INTEGER producto_id PK
        TEXT sku UK
        TEXT nombre_producto
        INTEGER categoria_id FK
        REAL costo_unitario "mayor que 0"
        REAL precio_unitario "mayor o igual al costo"
    }
    VENTAS {
        INTEGER venta_id PK
        INTEGER cliente_id FK
        DATE fecha_venta
        TEXT canal_venta "Ejecutivo Cuenta | Portal B2B | Licitación"
        TEXT estado "Completada | Pendiente | Cancelada"
    }
    DETALLE_VENTAS {
        INTEGER detalle_id PK
        INTEGER venta_id FK
        INTEGER producto_id FK
        INTEGER cantidad "mayor que 0"
        REAL precio_venta_aplicado
        REAL descuento_pct "entre 0 y 50"
    }
```

### Decisiones de diseño

- **Cabecera y detalle separados (`ventas` / `detalle_ventas`):** resuelven la relación N:M entre órdenes y productos y evitan repetir datos del cliente en cada línea.
- **`precio_venta_aplicado` en el detalle:** guarda el precio pactado en cada transacción. No es una redundancia: si el precio de lista de `productos` cambia, las ventas pasadas conservan su valor real (precios por licitación o negociación).
- **`categorias` como tabla propia:** evita la dependencia transitiva `producto → categoría → descripción`, que rompería la 3NF.
- **Restricciones en el propio esquema:**
  - `CHECK (precio_unitario >= costo_unitario)`: no se puede registrar un producto con precio de lista por debajo del costo.
  - `CHECK (descuento_pct BETWEEN 0 AND 50)`: limita los descuentos a un rango comercial razonable.
  - `CHECK (date(fecha_venta) IS fecha_venta)`: obliga al formato ISO `AAAA-MM-DD`, del que dependen `strftime()` y el orden cronológico.
  - `UNIQUE (venta_id, producto_id)`: un producto aparece una sola vez por orden, así no hay líneas duplicadas.
  - Dominios cerrados (`IN (...)`) para segmento, canal y estado.
- **Índices:** `idx_ventas_fecha` y `idx_ventas_estado_fecha` aceleran el filtro por estado y la agrupación por período; `idx_ventas_cliente`, `idx_productos_categoria` e `idx_detalle_producto` cubren los JOINs. El JOIN `ventas → detalle_ventas` usa el índice implícito de `UNIQUE (venta_id, producto_id)`.

---

## Reglas de negocio

Todas las consultas financieras aplican las mismas reglas:

| Regla | Implementación |
|-------|----------------|
| Solo cuentan las órdenes cerradas | `WHERE v.estado = 'Completada'` (el dataset incluye una orden `Cancelada` de $2,975 para comprobar el filtro) |
| Ingreso neto por línea | `cantidad × precio_venta_aplicado × (1 − descuento_pct / 100.0)` |
| Utilidad bruta por línea | `cantidad × (precio neto unitario − costo_unitario)` |
| Ticket por orden | Se totaliza cada `venta_id` **antes** de promediar (evita el *fan-out*) |

> Se divide entre `100.0` y no entre `100` para forzar la división decimal: en SQLite, `5 / 100` da `0` por ser división entera.

---

## Consultas analíticas y resultados

Los resultados corresponden al dataset incluido: 13 órdenes completadas entre el 4 de octubre y el 6 de diciembre de 2026.

### 1. Ventas por período, margen bruto y crecimiento MoM

Agrega las ventas por mes en un CTE y luego calcula, con funciones de ventana:

- `LAG()` → ingresos del mes anterior, para el **crecimiento mes contra mes (MoM)**.
- `SUM() OVER (ORDER BY periodo ROWS UNBOUNDED PRECEDING)` → **ingresos acumulados**.
- `NULLIF(..., 0)` → protege contra la división entre cero.

```sql
WITH ventas_mensuales AS (
    SELECT strftime('%Y-%m', v.fecha_venta) AS periodo,
           COUNT(DISTINCT v.venta_id)       AS total_ordenes,
           SUM(dv.cantidad * dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0)) AS ingresos_netos,
           ...
    FROM ventas v
    JOIN detalle_ventas dv ON v.venta_id = dv.venta_id
    JOIN productos p       ON dv.producto_id = p.producto_id
    WHERE v.estado = 'Completada'
    GROUP BY periodo
)
SELECT periodo, ...,
       ROUND((ingresos_netos - LAG(ingresos_netos) OVER w) * 100.0
             / NULLIF(LAG(ingresos_netos) OVER w, 0), 1) AS crecimiento_mom_pct
FROM ventas_mensuales
WINDOW w AS (ORDER BY periodo);
```

| Período | Órdenes | Unidades | Ingresos netos | Margen bruto | Margen % | Crec. MoM % | Ingresos acumulados |
|---------|--------:|---------:|---------------:|-------------:|---------:|------------:|--------------------:|
| 2026-10 | 4 | 55 | $4,589.23 | $1,739.23 | 37.9 | — | $4,589.23 |
| 2026-11 | 4 | 63 | $7,765.20 | $2,647.20 | 34.1 | 69.2 | $12,354.43 |
| 2026-12* | 5 | 86 | $13,170.33 | $4,452.32 | 33.8 | 69.6 | $25,524.76 |

\* Diciembre incluye solo los días 1 a 6.

### 2. Ticket promedio por segmento industrial y canal de venta

Un error frecuente es hacer `AVG()` directamente sobre las líneas del detalle: así se obtiene el promedio por **línea** y no por **orden**, y las órdenes con muchos productos pesan más (*fan-out*). Esta consulta primero totaliza cada orden en un CTE y después calcula el promedio, el mínimo y el máximo por segmento y canal.

```sql
WITH totales_por_orden AS (
    SELECT v.venta_id, c.segmento, v.canal_venta,
           SUM(dv.cantidad * dv.precio_venta_aplicado * (1 - dv.descuento_pct / 100.0)) AS monto_orden
    FROM ventas v
    JOIN clientes c        ON v.cliente_id = c.cliente_id
    JOIN detalle_ventas dv ON v.venta_id = dv.venta_id
    WHERE v.estado = 'Completada'
    GROUP BY v.venta_id, c.segmento, v.canal_venta      -- 1 fila por orden
)
SELECT segmento, canal_venta, COUNT(venta_id) AS ordenes_completadas,
       ROUND(AVG(monto_orden), 2) AS ticket_promedio, ...
FROM totales_por_orden
GROUP BY segmento, canal_venta;
```

| Segmento | Canal | Órdenes | Ticket promedio | Ticket mínimo | Ticket máximo |
|----------|-------|--------:|----------------:|--------------:|--------------:|
| Manufactura | Licitación | 2 | $3,041.40 | $2,608.20 | $3,474.60 |
| Alimentos y Bebidas | Ejecutivo Cuenta | 2 | $2,198.94 | $1,620.50 | $2,777.38 |
| Alimentos y Bebidas | Licitación | 1 | $2,143.60 | $2,143.60 | $2,143.60 |
| Manufactura | Ejecutivo Cuenta | 3 | $1,984.99 | $1,012.63 | $2,887.85 |
| Alimentos y Bebidas | Portal B2B | 2 | $1,862.00 | $1,482.00 | $2,242.00 |
| Logística | Portal B2B | 2 | $1,316.75 | $845.00 | $1,788.50 |
| Textil | Portal B2B | 1 | $588.00 | $588.00 | $588.00 |

### 3. Ranking de productos por ingresos y rentabilidad

Calcula las métricas de cada producto en un CTE y las clasifica con funciones de ventana:

- `RANK() OVER (ORDER BY ingresos_netos DESC)` → ranking por facturación.
- `RANK() OVER (ORDER BY utilidad_bruta DESC)` → ranking por utilidad.
- `SUM(ingresos_netos) OVER ()` → total general sin colapsar filas, para la **participación %**.
- Suma acumulada sobre el total → **participación acumulada** (curva de Pareto / ABC).

```sql
SELECT RANK() OVER (ORDER BY ingresos_netos DESC) AS ranking,
       sku, nombre_producto, ...,
       ROUND(utilidad_bruta * 100.0 / NULLIF(ingresos_netos, 0), 1) AS margen_pct,
       RANK() OVER (ORDER BY utilidad_bruta DESC) AS ranking_utilidad,
       ROUND(ingresos_netos * 100.0 / SUM(ingresos_netos) OVER (), 1) AS participacion_ingresos_pct,
       ROUND(SUM(ingresos_netos) OVER (ORDER BY ingresos_netos DESC ROWS UNBOUNDED PRECEDING) * 100.0
             / SUM(ingresos_netos) OVER (), 1) AS participacion_acumulada_pct
FROM metricas_producto;
```

| # | SKU | Producto | Categoría | Uds. | Ingresos netos | Utilidad bruta | Margen % | # Utilidad | Part. % | Part. acum. % |
|--:|-----|----------|-----------|-----:|---------------:|---------------:|---------:|-----------:|--------:|--------------:|
| 1 | AUT-102 | Variador de Frecuencia 3HP 220V | Automatización y Control | 17 | $5,395.80 | $1,825.80 | 33.8 | 1 | 21.1 | 21.1 |
| 2 | AUT-103 | PLC Compacto 14 E / 10 S | Automatización y Control | 10 | $4,459.00 | $1,359.00 | 30.5 | 2 | 17.5 | 38.6 |
| 3 | SEG-401 | Cortina Óptica de Seguridad 600mm Tipo 4 | Seguridad Industrial | 9 | $3,799.60 | $1,189.60 | 31.3 | 3 | 14.9 | 53.5 |
| 4 | ELE-302 | Motor Trifásico 5HP 1800RPM | Potencia Eléctrica | 6 | $3,320.10 | $1,040.10 | 31.3 | 4 | 13.0 | 66.5 |
| 5 | AUT-101 | Sensor Inductivo M18 PNP 24VDC | Automatización y Control | 70 | $2,579.50 | $1,039.50 | 40.3 | 5 | 10.1 | 76.6 |
| 6 | NEU-202 | Cilindro Neumático ISO 15552 63x200mm | Neumática | 20 | $2,208.00 | $848.00 | 38.4 | 6 | 8.7 | 85.3 |
| 7 | NEU-201 | Electroválvula 5/2 Doble Solenoide 24V | Neumática | 35 | $1,986.50 | $796.50 | 40.1 | 7 | 7.8 | 93.0 |
| 8 | ELE-301 | Contactor Tripolar 32A Bobina 110VAC | Potencia Eléctrica | 37 | $1,776.25 | $740.25 | 41.7 | 8 | 7.0 | 100.0 |

---

## Hallazgos principales

- **Crecimiento sostenido:** los ingresos netos crecieron alrededor de 69 % mes contra mes en noviembre y en diciembre. En solo seis días, diciembre ya supera a todo noviembre.
- **Margen en descenso:** el margen bruto pasó de 37.9 % a 33.8 %. El crecimiento se apoya en equipos de alto valor (variadores, PLCs, motores) con más descuento y menor margen porcentual.
- **Licitaciones de Manufactura = órdenes más grandes:** tienen el ticket promedio más alto ($3,041), cerca de 5 veces el de Textil por Portal B2B ($588).
- **Concentración (Pareto):** 4 de los 8 SKUs (50 % del catálogo) generan el 66.5 % de los ingresos; solo los productos de Automatización y Control aportan casi la mitad (48.7 %).
- **Volumen frente a rentabilidad:** los consumibles de bajo precio (sensores, contactores, electroválvulas) tienen el mejor margen (40–42 %) pero poco peso en la facturación. Son candidatos a venta cruzada en las órdenes grandes.

---

## Licencia

Distribuido bajo la licencia [CC0 1.0 Universal](LICENSE).
