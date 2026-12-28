const { pool } = require('../config/database');
const {
  jsonResponse,
  getJsonBody,
  isEmpty,
  isSet,
  hasKey,
  toBoolInt,
  toInt,
} = require('../helpers/http');

async function handleCampanhasRoutes(req, res, method, id, action) {
  if (method === 'GET' && id === null) {
    const query = req.query || {};
    const conditions = [];
    const params = [];

    if (!isEmpty(query.ubs_id)) {
      conditions.push('ubs_id = ?');
      params.push(toInt(query.ubs_id, 0));
    }

    const whereSql = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(
      `SELECT * FROM campanhas ${whereSql} ORDER BY id DESC`,
      params,
    );
    return jsonResponse(res, rows);
  }

  if (method === 'POST' && id === null) {
    const body = getJsonBody(req);
    if (isEmpty(body.titulo)) {
      return jsonResponse(res, { erro: 'titulo da campanha é obrigatório.' }, 400);
    }

    const [result] = await pool.execute(
      `INSERT INTO campanhas
         (ubs_id, titulo, descricao, localizacao, data_inicio, data_fim, imagem_url,
          publico_alvo, horario_realizacao, servicos_ofertados, atividades_disponiveis, categoria_flag, publicada)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        toInt(body.ubs_id, 1),
        body.titulo,
        body.descricao ?? 'Descrição sobre a campanha.',
        body.localizacao ?? 'UBS Santa Luzia',
        body.data_inicio ?? null,
        body.data_fim ?? null,
        body.imagem_url ?? null,
        body.publico_alvo ?? null,
        body.horario_realizacao ?? null,
        body.servicos_ofertados ?? null,
        body.atividades_disponiveis ?? null,
        !isEmpty(body.categoria_flag) ? String(body.categoria_flag).trim() : 'Campanha',
        isSet(body.publicada) ? toBoolInt(body.publicada, 0) : 0,
      ],
    );

    const [rows] = await pool.execute('SELECT * FROM campanhas WHERE id = ?', [
      result.insertId,
    ]);
    return jsonResponse(res, rows[0], 201);
  }

  if (method === 'PATCH' && id !== null && action === 'publicar') {
    const [currentRows] = await pool.execute('SELECT * FROM campanhas WHERE id = ?', [id]);
    if (currentRows.length === 0) {
      return jsonResponse(res, { erro: 'Campanha não encontrada.' }, 404);
    }

    await pool.execute('UPDATE campanhas SET publicada = 1 WHERE id = ?', [id]);

    const [rows] = await pool.execute('SELECT * FROM campanhas WHERE id = ?', [id]);
    return jsonResponse(res, rows[0]);
  }

  if (method === 'PUT' && id !== null) {
    const [currentRows] = await pool.execute('SELECT * FROM campanhas WHERE id = ?', [id]);
    const atual = currentRows[0];
    if (!atual) {
      return jsonResponse(res, { erro: 'Campanha não encontrada.' }, 404);
    }

    const body = getJsonBody(req);
    const publicadaAtual = Number(atual.publicada);
    await pool.execute(
      `UPDATE campanhas
       SET titulo = ?, descricao = ?, localizacao = ?, data_inicio = ?, data_fim = ?, imagem_url = ?,
           publico_alvo = ?, horario_realizacao = ?, servicos_ofertados = ?, atividades_disponiveis = ?, categoria_flag = ?, publicada = ?
       WHERE id = ?`,
      [
        body.titulo ?? atual.titulo,
        body.descricao ?? atual.descricao,
        body.localizacao ?? atual.localizacao,
        hasKey(body, 'data_inicio') ? body.data_inicio : atual.data_inicio,
        hasKey(body, 'data_fim') ? body.data_fim : atual.data_fim,
        hasKey(body, 'imagem_url') ? body.imagem_url : atual.imagem_url,
        hasKey(body, 'publico_alvo') ? body.publico_alvo : atual.publico_alvo,
        hasKey(body, 'horario_realizacao') ? body.horario_realizacao : atual.horario_realizacao,
        hasKey(body, 'servicos_ofertados') ? body.servicos_ofertados : atual.servicos_ofertados,
        hasKey(body, 'atividades_disponiveis')
          ? body.atividades_disponiveis
          : atual.atividades_disponiveis,
        hasKey(body, 'categoria_flag')
          ? !isEmpty(body.categoria_flag)
            ? String(body.categoria_flag).trim()
            : 'Campanha'
          : atual.categoria_flag || 'Campanha',
        isSet(body.publicada) ? toBoolInt(body.publicada, publicadaAtual) : publicadaAtual,
        id,
      ],
    );

    const [rows] = await pool.execute('SELECT * FROM campanhas WHERE id = ?', [id]);
    return jsonResponse(res, rows[0]);
  }

  if (method === 'DELETE' && id !== null) {
    const [result] = await pool.execute('DELETE FROM campanhas WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return jsonResponse(res, { erro: 'Campanha não encontrada.' }, 404);
    }
    return jsonResponse(res, null, 204);
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleCampanhasRoutes };
