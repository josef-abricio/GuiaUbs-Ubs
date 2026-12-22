const { pool } = require('../config/database');
const { jsonResponse, isEmpty, toInt } = require('../helpers/http');

async function handleNoticiasRoutes(req, res, method, id) {
  if (method !== 'GET') {
    return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
  }

  const query = req.query || {};
  const conditions = ['publicada = 1'];
  const params = [];

  if (!isEmpty(query.ubs_id)) {
    conditions.push('ubs_id = ?');
    params.push(toInt(query.ubs_id, 0));
  }
  if (!isEmpty(query.q)) {
    conditions.push('(titulo LIKE ? OR resumo LIKE ? OR conteudo LIKE ?)');
    const like = `%${query.q}%`;
    params.push(like, like, like);
  }

  const whereSql = `WHERE ${conditions.join(' AND ')}`;

  if (id === null) {
    const [rows] = await pool.execute(
      `SELECT * FROM noticias ${whereSql} ORDER BY id DESC`,
      params,
    );
    return jsonResponse(res, rows);
  }

  const [rows] = await pool.execute(
    'SELECT * FROM noticias WHERE id = ? AND publicada = 1',
    [id],
  );
  if (rows.length === 0) {
    return jsonResponse(res, { erro: 'Notícia não encontrada.' }, 404);
  }
  return jsonResponse(res, rows[0]);
}

module.exports = { handleNoticiasRoutes };
