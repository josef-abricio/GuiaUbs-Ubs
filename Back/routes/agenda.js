const { pool } = require('../config/database');
const {
  jsonResponse,
  getJsonBody,
  isEmpty,
  isSet,
  toBoolInt,
  toInt,
} = require('../helpers/http');

const DAYS = ['seg', 'ter', 'qua', 'qui', 'sex', 'sab', 'dom'];

async function handleEspecialidadesRoutes(req, res, method) {
  if (method === 'GET') {
    const [rows] = await pool.query(
      'SELECT id, nome, descricao FROM especialidades ORDER BY nome ASC',
    );
    return jsonResponse(res, rows);
  }

  if (method === 'POST') {
    const body = getJsonBody(req);
    if (isEmpty(body.nome) || isEmpty(body.descricao)) {
      return jsonResponse(res, { erro: 'Informe nome e descricao da especialidade.' }, 400);
    }

    const [result] = await pool.execute(
      'INSERT INTO especialidades (nome, descricao) VALUES (?, ?)',
      [body.nome, body.descricao],
    );
    const [rows] = await pool.execute(
      'SELECT id, nome, descricao FROM especialidades WHERE id = ?',
      [result.insertId],
    );
    return jsonResponse(res, rows[0], 201);
  }

  return jsonResponse(res, { erro: 'Método não suportado.' }, 405);
}

async function handleAtendimentosRoutes(req, res, method, id) {
  if (method === 'GET' && id === null) {
    const query = req.query || {};
    const conditions = [];
    const params = [];

    if (!isEmpty(query.ubs_id)) {
      conditions.push('a.ubs_id = ?');
      params.push(toInt(query.ubs_id, 0));
    }
    if (!isEmpty(query.q)) {
      conditions.push('(e.nome LIKE ? OR e.descricao LIKE ?)');
      const like = `%${query.q}%`;
      params.push(like, like);
    }

    const whereSql = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(
      `SELECT
         a.id, a.ubs_id, a.especialidade_id,
         a.seg, a.ter, a.qua, a.qui, a.sex, a.sab, a.dom,
         a.status_atendimento,
         a.aviso_flag,
         a.informacoes_adicionais,
         e.nome AS especialidade_nome,
         e.descricao AS especialidade_descricao
       FROM atendimentos_ubs a
       INNER JOIN especialidades e ON e.id = a.especialidade_id
       ${whereSql}
       ORDER BY a.id ASC`,
      params,
    );
    return jsonResponse(res, rows);
  }

  if (method === 'POST' && id === null) {
    const body = getJsonBody(req);
    const ubsId = toInt(body.ubs_id, 1);
    const espId = toInt(body.especialidade_id, 0);

    if (espId <= 0) {
      return jsonResponse(res, { erro: 'especialidade_id é obrigatório.' }, 400);
    }

    const days = DAYS.map((day) => toBoolInt(body[day], 0));
    const statusAtendimento =
      !isEmpty(body.status_atendimento)
        ? String(body.status_atendimento).trim()
        : 'Atendimento normal';
    const avisoFlag =
      !isEmpty(body.aviso_flag)
        ? String(body.aviso_flag).trim()
        : null;
    const informacoesAdicionais =
      !isEmpty(body.informacoes_adicionais)
        ? String(body.informacoes_adicionais).trim()
        : null;

    const [existing] = await pool.execute(
      'SELECT id FROM atendimentos_ubs WHERE ubs_id = ? AND especialidade_id = ?',
      [ubsId, espId],
    );

    let targetId;
    let status;

    if (existing.length && existing[0].id) {
      const existingId = toInt(existing[0].id, 0);
      await pool.execute(
        `UPDATE atendimentos_ubs
         SET seg = ?, ter = ?, qua = ?, qui = ?, sex = ?, sab = ?, dom = ?, status_atendimento = ?, aviso_flag = ?, informacoes_adicionais = ?
         WHERE id = ?`,
        [...days, statusAtendimento, avisoFlag, informacoesAdicionais, existingId],
      );
      targetId = existingId;
      status = 200;
    } else {
      const [result] = await pool.execute(
        `INSERT INTO atendimentos_ubs (ubs_id, especialidade_id, seg, ter, qua, qui, sex, sab, dom, status_atendimento, aviso_flag, informacoes_adicionais)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [ubsId, espId, ...days, statusAtendimento, avisoFlag, informacoesAdicionais],
      );
      targetId = result.insertId;
      status = 201;
    }

    const [rows] = await pool.execute(
      `SELECT a.*, e.nome AS especialidade_nome, e.descricao AS especialidade_descricao
       FROM atendimentos_ubs a
       INNER JOIN especialidades e ON e.id = a.especialidade_id
       WHERE a.id = ?`,
      [targetId],
    );
    return jsonResponse(res, rows[0], status);
  }

  if (method === 'PUT' && id !== null) {
    const [currentRows] = await pool.execute('SELECT * FROM atendimentos_ubs WHERE id = ?', [id]);
    const atual = currentRows[0];
    if (!atual) {
      return jsonResponse(res, { erro: 'Atendimento não encontrado.' }, 404);
    }

    const body = getJsonBody(req);
    const values = DAYS.map((day) =>
      isSet(body[day]) ? toBoolInt(body[day], Number(atual[day])) : Number(atual[day]),
    );
    const statusAtendimento =
      body.status_atendimento !== undefined
        ? String(body.status_atendimento).trim() || 'Atendimento normal'
        : atual.status_atendimento || 'Atendimento normal';
    const avisoFlag =
      body.aviso_flag !== undefined
        ? (!isEmpty(body.aviso_flag) ? String(body.aviso_flag).trim() : null)
        : atual.aviso_flag || null;
    const informacoesAdicionais =
      body.informacoes_adicionais !== undefined
        ? (!isEmpty(body.informacoes_adicionais)
            ? String(body.informacoes_adicionais).trim()
            : null)
        : atual.informacoes_adicionais || null;

    await pool.execute(
      `UPDATE atendimentos_ubs
       SET seg = ?, ter = ?, qua = ?, qui = ?, sex = ?, sab = ?, dom = ?, status_atendimento = ?, aviso_flag = ?, informacoes_adicionais = ?
       WHERE id = ?`,
      [...values, statusAtendimento, avisoFlag, informacoesAdicionais, id],
    );

    const [rows] = await pool.execute('SELECT * FROM atendimentos_ubs WHERE id = ?', [id]);
    return jsonResponse(res, rows[0]);
  }

  if (method === 'DELETE' && id !== null) {
    const [result] = await pool.execute('DELETE FROM atendimentos_ubs WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return jsonResponse(res, { erro: 'Atendimento não encontrado.' }, 404);
    }
    return jsonResponse(res, null, 204);
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleEspecialidadesRoutes, handleAtendimentosRoutes };
