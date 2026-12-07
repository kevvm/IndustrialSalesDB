/**
 * Ejecutor de IndustrialSalesDB.
 *
 * 1. Regenera ventas_b2b.db desde cero (esquema + datos de prueba).
 * 2. Verifica la integridad referencial y física de la base.
 * 3. Ejecuta las consultas analíticas de sql/03_queries.sql y las imprime.
 *
 * Uso: node src/run_queries.js   (o: npm start)
 */
const sqlite3 = require('sqlite3');
const fs = require('fs');
const path = require('path');

const RAIZ = path.join(__dirname, '..');
const DB_PATH = path.join(RAIZ, 'ventas_b2b.db');

const leerSql = (archivo) => fs.readFileSync(path.join(RAIZ, 'sql', archivo), 'utf8');

// Envoltorios con promesas sobre la API de callbacks de sqlite3
const abrir = (ruta) =>
  new Promise((resolve, reject) => {
    const db = new sqlite3.Database(ruta, (err) => (err ? reject(err) : resolve(db)));
  });
const ejecutar = (db, sql) => new Promise((resolve, reject) => db.exec(sql, (err) => (err ? reject(err) : resolve())));
const consultar = (db, sql) => new Promise((resolve, reject) => db.all(sql, [], (err, filas) => (err ? reject(err) : resolve(filas))));
const cerrar = (db) => new Promise((resolve, reject) => db.close((err) => (err ? reject(err) : resolve())));

/**
 * Divide el archivo de consultas en sentencias individuales.
 * Corta en cada ';' de fin de línea y toma el título del encabezado "-- CONSULTA N: ...".
 */
function separarConsultas(sql) {
  return sql
    .split(/;\s*$/m)
    .map((bloque) => bloque.trim())
    .filter((bloque) => /\bSELECT\b/i.test(bloque))
    .map((bloque, i) => {
      const encabezado = bloque.match(/^--\s*(CONSULTA\s+\d+:.*)$/m);
      return { titulo: encabezado ? encabezado[1].trim() : `CONSULTA ${i + 1}`, sql: bloque };
    });
}

async function main() {
  if (fs.existsSync(DB_PATH)) fs.unlinkSync(DB_PATH);
  const db = await abrir(DB_PATH);

  try {
    // Esquema y datos dentro de una transacción: si algo falla no queda una base a medias
    await ejecutar(db, 'PRAGMA foreign_keys = ON;');
    await ejecutar(db, `BEGIN;\n${leerSql('01_schema.sql')}\n${leerSql('02_seed.sql')}\nCOMMIT;`);

    // Validaciones de integridad
    const violacionesFk = await consultar(db, 'PRAGMA foreign_key_check;');
    const [{ integrity_check: integridad }] = await consultar(db, 'PRAGMA integrity_check;');
    if (violacionesFk.length > 0 || integridad !== 'ok') {
      throw new Error(`Integridad comprometida: ${violacionesFk.length} violaciones de FK, integrity_check=${integridad}`);
    }

    const [conteo] = await consultar(
      db,
      `SELECT
         (SELECT COUNT(*) FROM clientes)       AS clientes,
         (SELECT COUNT(*) FROM productos)      AS productos,
         (SELECT COUNT(*) FROM ventas)         AS ventas,
         (SELECT COUNT(*) FROM detalle_ventas) AS lineas_detalle`
    );
    console.log('Base de datos regenerada: ventas_b2b.db');
    console.log('Integridad referencial: OK |', Object.entries(conteo).map(([k, v]) => `${k}=${v}`).join(', '));

    // Consultas analíticas (en orden, una tras otra)
    for (const { titulo, sql } of separarConsultas(leerSql('03_queries.sql'))) {
      const filas = await consultar(db, sql);
      console.log(`\n=== ${titulo} ===`);
      console.table(filas);
    }
  } finally {
    await cerrar(db);
  }
}

main().catch((err) => {
  console.error('\nError:', err.message);
  process.exitCode = 1;
});
