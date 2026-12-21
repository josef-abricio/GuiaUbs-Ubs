const { pool } = require('../config/database');
const {
  jsonResponse,
  getJsonBody,
  isEmpty,
  isSet,
  toBoolInt,
  toInt,
} = require('../helpers/http');

async function handleVacinasRoutes(req, res, method, id) {
  if (method === 'GET' && id === null) {
    const query = req.query || {};
    const conditions = [];
    const params = [];

    if (!isEmpty(query.ubs_id)) {
      conditions.push('ubs_id = ?');
      params.push(toInt(query.ubs_id, 0));
    }
    if (!isEmpty(query.q)) {
      conditions.push('(nome LIKE ? OR publico_alvo LIKE ?)');
      const like = `%${query.q}%`;
      params.push(like, like);
    }

    const whereSql = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(`SELECT * FROM vacinas ${whereSql} ORDER BY id ASC`, params);
    return jsonResponse(res, rows);
  }

  if (method === 'POST' && id === null) {
    const body = getJsonBody(req);
    if (isEmpty(body.nome)) {
      return jsonResponse(res, { erro: 'nome da vacina é obrigatório.' }, 400);
    }

    const [result] = await pool.execute(
      `INSERT INTO vacinas (ubs_id, nome, disponivel, publico_alvo, data_prevista)
       VALUES (?, ?, ?, ?, ?)`,
      [
        toInt(body.ubs_id, 1),
        body.nome,
        isSet(body.disponivel) ? toBoolInt(body.disponivel, 1) : 1,
        body.publico_alvo ?? 'Todas as idades',
        body.data_prevista ?? 'A definir',
      ],
    );

    const [rows] = await pool.execute('SELECT * FROM vacinas WHERE id = ?', [result.insertId]);
    return jsonResponse(res, rows[0], 201);
  }

  if (method === 'PUT' && id !== null) {
    const [currentRows] = await pool.execute('SELECT * FROM vacinas WHERE id = ?', [id]);
    const atual = currentRows[0];
    if (!atual) {
      return jsonResponse(res, { erro: 'Vacina não encontrada.' }, 404);
    }

    const body = getJsonBody(req);
    const disponivelAtual = Number(atual.disponivel);
    await pool.execute(
      `UPDATE vacinas
       SET nome = ?, disponivel = ?, publico_alvo = ?, data_prevista = ?
       WHERE id = ?`,
      [
        body.nome ?? atual.nome,
        isSet(body.disponivel) ? toBoolInt(body.disponivel, disponivelAtual) : disponivelAtual,
        body.publico_alvo ?? atual.publico_alvo,
        body.data_prevista ?? atual.data_prevista,
        id,
      ],
    );

    const [rows] = await pool.execute('SELECT * FROM vacinas WHERE id = ?', [id]);
    return jsonResponse(res, rows[0]);
  }

  if (method === 'DELETE' && id !== null) {
    const [result] = await pool.execute('DELETE FROM vacinas WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return jsonResponse(res, { erro: 'Vacina não encontrada.' }, 404);
    }
    return jsonResponse(res, null, 204);
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleVacinasRoutes };
