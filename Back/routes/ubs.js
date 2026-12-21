const { pool } = require('../config/database');
const {
  jsonResponse,
  getJsonBody,
  isEmpty,
  isSet,
  hasKey,
  toBoolInt,
} = require('../helpers/http');

const UBS_COLUMNS =
  'id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email';

async function handleUbsRoutes(req, res, method, id) {
  if (method === 'GET' && id === null) {
    const [rows] = await pool.query(`SELECT ${UBS_COLUMNS} FROM ubs ORDER BY id ASC`);
    return jsonResponse(res, rows);
  }

  if (method === 'GET' && id !== null) {
    const [rows] = await pool.execute(`SELECT ${UBS_COLUMNS} FROM ubs WHERE id = ?`, [id]);
    if (rows.length === 0) {
      return jsonResponse(res, { erro: 'UBS não encontrada.' }, 404);
    }
    return jsonResponse(res, rows[0]);
  }

  if (method === 'POST' && id === null) {
    const body = getJsonBody(req);
    const required = ['nome', 'bairro', 'endereco', 'telefone', 'horario_funcionamento'];
    for (const field of required) {
      if (isEmpty(body[field])) {
        return jsonResponse(
          res,
          {
            erro: 'Campos obrigatórios: nome, bairro, endereco, telefone, horario_funcionamento.',
          },
          400,
        );
      }
    }

    const [result] = await pool.execute(
      `INSERT INTO ubs (nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        body.nome,
        body.bairro,
        body.endereco,
        body.telefone,
        body.horario_funcionamento,
        body.imagem_url ?? null,
        isSet(body.ativa) ? toBoolInt(body.ativa, 1) : 1,
        body.email ?? null,
      ],
    );

    const [rows] = await pool.execute(`SELECT ${UBS_COLUMNS} FROM ubs WHERE id = ?`, [
      result.insertId,
    ]);
    return jsonResponse(res, rows[0], 201);
  }

  if (method === 'PUT' && id !== null) {
    const [currentRows] = await pool.execute('SELECT * FROM ubs WHERE id = ?', [id]);
    const atual = currentRows[0];
    if (!atual) {
      return jsonResponse(res, { erro: 'UBS não encontrada.' }, 404);
    }

    const body = getJsonBody(req);
    const ativaAtual = Number(atual.ativa);
    await pool.execute(
      `UPDATE ubs
       SET nome = ?, bairro = ?, endereco = ?, telefone = ?, horario_funcionamento = ?, imagem_url = ?, ativa = ?
       WHERE id = ?`,
      [
        body.nome ?? atual.nome,
        body.bairro ?? atual.bairro,
        body.endereco ?? atual.endereco,
        body.telefone ?? atual.telefone,
        body.horario_funcionamento ?? atual.horario_funcionamento,
        hasKey(body, 'imagem_url') ? body.imagem_url : atual.imagem_url,
        isSet(body.ativa) ? toBoolInt(body.ativa, ativaAtual) : ativaAtual,
        id,
      ],
    );

    const [rows] = await pool.execute(`SELECT ${UBS_COLUMNS} FROM ubs WHERE id = ?`, [id]);
    return jsonResponse(res, rows[0]);
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleUbsRoutes };
