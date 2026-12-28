const { pool } = require('../config/database');
const {
  jsonResponse,
  getJsonBody,
  isEmpty,
  hasKey,
  toInt,
} = require('../helpers/http');

async function handleMedicamentosRoutes(req, res, method, id) {
  if (method === 'GET' && id === null) {
    const query = req.query || {};
    const conditions = [];
    const params = [];

    if (!isEmpty(query.ubs_id)) {
      conditions.push('ubs_id = ?');
      params.push(toInt(query.ubs_id, 0));
    }
    if (!isEmpty(query.q)) {
      conditions.push('(nome_comercial LIKE ? OR principio_ativo LIKE ?)');
      const like = `%${query.q}%`;
      params.push(like, like);
    }

    const whereSql = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(
      `SELECT * FROM medicamentos ${whereSql} ORDER BY id DESC`,
      params,
    );
    return jsonResponse(res, rows);
  }

  if (method === 'POST' && id === null) {
    const body = getJsonBody(req);
    if (isEmpty(body.nome_comercial)) {
      return jsonResponse(res, { erro: 'nome_comercial é obrigatório.' }, 400);
    }

    const [result] = await pool.execute(
      `INSERT INTO medicamentos
         (ubs_id, nome_comercial, status, principio_ativo, dosagem, via_administracao, registro_anvisa, fabricante, lote_validade, disponibilidade_local, caf_url)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        toInt(body.ubs_id, 1),
        body.nome_comercial,
        body.status ?? 'Disponível',
        body.principio_ativo ?? null,
        body.dosagem ?? null,
        body.via_administracao ?? null,
        body.registro_anvisa ?? null,
        body.fabricante ?? null,
        body.lote_validade ?? null,
        body.disponibilidade_local === 'caf' ? 'caf' : 'ubs',
        body.caf_url ?? null,
      ],
    );

    const [rows] = await pool.execute('SELECT * FROM medicamentos WHERE id = ?', [
      result.insertId,
    ]);
    return jsonResponse(res, rows[0], 201);
  }

  if (method === 'PUT' && id !== null) {
    const [currentRows] = await pool.execute('SELECT * FROM medicamentos WHERE id = ?', [id]);
    const atual = currentRows[0];
    if (!atual) {
      return jsonResponse(res, { erro: 'Medicamento não encontrado.' }, 404);
    }

    const body = getJsonBody(req);
    await pool.execute(
      `UPDATE medicamentos
       SET nome_comercial = ?, status = ?, principio_ativo = ?, dosagem = ?, via_administracao = ?, registro_anvisa = ?, fabricante = ?, lote_validade = ?, disponibilidade_local = ?, caf_url = ?
       WHERE id = ?`,
      [
        body.nome_comercial ?? atual.nome_comercial,
        body.status ?? atual.status,
        hasKey(body, 'principio_ativo') ? body.principio_ativo : atual.principio_ativo,
        hasKey(body, 'dosagem') ? body.dosagem : atual.dosagem,
        hasKey(body, 'via_administracao') ? body.via_administracao : atual.via_administracao,
        hasKey(body, 'registro_anvisa') ? body.registro_anvisa : atual.registro_anvisa,
        hasKey(body, 'fabricante') ? body.fabricante : atual.fabricante,
        hasKey(body, 'lote_validade') ? body.lote_validade : atual.lote_validade,
        hasKey(body, 'disponibilidade_local')
          ? body.disponibilidade_local === 'caf'
            ? 'caf'
            : 'ubs'
          : atual.disponibilidade_local || 'ubs',
        hasKey(body, 'caf_url') ? body.caf_url : atual.caf_url,
        id,
      ],
    );

    const [rows] = await pool.execute('SELECT * FROM medicamentos WHERE id = ?', [id]);
    return jsonResponse(res, rows[0]);
  }

  if (method === 'DELETE' && id !== null) {
    const [result] = await pool.execute('DELETE FROM medicamentos WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return jsonResponse(res, { erro: 'Medicamento não encontrado.' }, 404);
    }
    return jsonResponse(res, null, 204);
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleMedicamentosRoutes };
