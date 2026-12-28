const crypto = require('crypto');

function slugifyUbsName(value) {
  const slug = String(value || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 32)
    .replace(/-+$/g, '');
  return slug || 'ubs';
}

function buildUbsPublicCode(nome) {
  const suffix = crypto.randomBytes(3).toString('hex');
  return `${slugifyUbsName(nome)}-${suffix}`;
}

async function generateUniqueUbsPublicCode(pool, nome) {
  for (let attempt = 0; attempt < 10; attempt += 1) {
    const code = buildUbsPublicCode(nome);
    const [rows] = await pool.execute(
      'SELECT id FROM ubs WHERE codigo_publico = ? LIMIT 1',
      [code],
    );
    if (rows.length === 0) return code;
  }
  return `${slugifyUbsName(nome)}-${crypto.randomBytes(6).toString('hex')}`;
}

async function ensureUbsPublicCodes(pool) {
  const [cols] = await pool.query('SHOW COLUMNS FROM ubs');
  const hasCodigo = cols.some((c) => c.Field.toLowerCase() === 'codigo_publico');
  if (!hasCodigo) {
    await pool
      .query('ALTER TABLE ubs ADD COLUMN codigo_publico VARCHAR(64) NULL')
      .catch((err) => {
        if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
      });
  }

  const [indexes] = await pool.query(
    "SHOW INDEX FROM ubs WHERE Key_name = 'uq_ubs_codigo_publico'",
  );
  if (indexes.length === 0) {
    await pool
      .query('ALTER TABLE ubs ADD UNIQUE KEY uq_ubs_codigo_publico (codigo_publico)')
      .catch((err) => {
        if (err?.code !== 'ER_DUP_KEYNAME') throw err;
      });
  }

  const [rows] = await pool.query(
    "SELECT id, nome FROM ubs WHERE codigo_publico IS NULL OR TRIM(codigo_publico) = ''",
  );
  for (const row of rows) {
    const code = await generateUniqueUbsPublicCode(pool, row.nome);
    await pool.execute('UPDATE ubs SET codigo_publico = ? WHERE id = ?', [code, row.id]);
  }
}

module.exports = {
  slugifyUbsName,
  buildUbsPublicCode,
  generateUniqueUbsPublicCode,
  ensureUbsPublicCodes,
};
