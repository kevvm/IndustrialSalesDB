const sqlite3 = require('sqlite3').verbose();
const fs = require('fs');
const path = require('path');

const dbPath = path.join(__dirname, '..', 'ventas_b2b.db');
if (fs.existsSync(dbPath)) fs.unlinkSync(dbPath);

const db = new sqlite3.Database(dbPath);

const schemaSql = fs.readFileSync(path.join(__dirname, '..', 'sql', '01_schema.sql'), 'utf8');
const seedSql = fs.readFileSync(path.join(__dirname, '..', 'sql', '02_seed.sql'), 'utf8');
const queriesSql = fs.readFileSync(path.join(__dirname, '..', 'sql', '03_queries.sql'), 'utf8');

const consultas = queriesSql
  .split(';')
  .map((q) => q.trim())
  .filter((q) => q.length > 0 && !q.startsWith('--') || q.includes('SELECT'));

db.serialize(() => {
  db.exec(schemaSql);
  db.exec(seedSql);

  const titulos = [
    '1. VENTAS POR PERÍODO (MENSUAL Y CRECIMIENTO MoM)',
    '2. TICKET PROMEDIO POR SEGMENTO Y CANAL',
    '3. RANKING DE PRODUCTOS Y PARTICIPACIÓN DE INGRESOS'
  ];

  consultas.forEach((sql, idx) => {
    db.all(sql, [], (err, rows) => {
      if (err) {
        console.error(`Error en consulta ${idx + 1}:`, err.message);
        return;
      }
      console.log(`\n=== ${titulos[idx] || `CONSULTA ${idx + 1}`} ===`);
      console.table(rows);
    });
  });
});

db.close();