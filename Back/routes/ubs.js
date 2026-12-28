const { pool } = require('../config/database');
const {
  jsonResponse,
  getJsonBody,
  isEmpty,
  isSet,
  hasKey,
  toBoolInt,
} = require('../helpers/http');
const { hashPassword } = require('../helpers/auth');
const { generateUniqueUbsPublicCode } = require('../helpers/publicCode');

const UBS_COLUMNS =
  'id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email, `nivel_permisão`, responsavel, codigo_publico';
const PUBLIC_UBS_COLUMNS =
  'id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, codigo_publico';

function normalizeNivel(nivel) {
  const val = String(nivel ?? 'ubs').trim().toLowerCase();
  return val === 'administrador' ? 'administrador' : 'ubs';
}

async function handleUbsRoutes(req, res, method, id, action = null, rawSegment1 = null) {
  if (method === 'GET' && rawSegment1 === 'resumo') {
    const [[ubsStats]] = await pool.query(`
      SELECT
        COUNT(*) AS total_ubs,
        SUM(CASE WHEN ativa = 1 THEN 1 ELSE 0 END) AS ubs_ativas,
        SUM(CASE WHEN LOWER(\`nivel_permisão\`) = 'administrador' THEN 1 ELSE 0 END) AS total_admins
      FROM ubs
    `);
    const [[campStats]] = await pool.query('SELECT COUNT(*) AS total FROM campanhas');
    const [[vacStats]] = await pool.query('SELECT COUNT(*) AS total FROM vacinas');
    const [[medStats]] = await pool.query('SELECT COUNT(*) AS total FROM medicamentos');
    const [[atendStats]] = await pool.query('SELECT COUNT(*) AS total FROM atendimentos_ubs');

    return jsonResponse(res, {
      total_ubs: Number(ubsStats?.total_ubs || 0),
      ubs_ativas: Number(ubsStats?.ubs_ativas || 0),
      total_admins: Number(ubsStats?.total_admins || 0),
      total_campanhas: Number(campStats?.total || 0),
      total_vacinas: Number(vacStats?.total || 0),
      total_medicamentos: Number(medStats?.total || 0),
      total_atendimentos: Number(atendStats?.total || 0),
    });
  }

  if (method === 'GET' && rawSegment1 === 'codigo') {
    const codigo = String(action || '').trim();
    if (!codigo) {
      return jsonResponse(res, { erro: 'Código da unidade é obrigatório.' }, 400);
    }
    const [rows] = await pool.execute(
      `SELECT ${PUBLIC_UBS_COLUMNS} FROM ubs WHERE codigo_publico = ? LIMIT 1`,
      [codigo],
    );
    if (rows.length === 0) {
      return jsonResponse(res, { erro: 'Unidade não encontrada para este QR Code.' }, 404);
    }
    return jsonResponse(res, rows[0]);
  }

  if (method === 'GET' && id === null) {
    const q = String((req.query && req.query.q) || '').trim();
    const ativaParam = String((req.query && req.query.ativa) || '').trim().toLowerCase();
    const conditions = [];
    const params = [];

    if (ativaParam === '1' || ativaParam === 'true') {
      conditions.push('ativa = 1');
    }
    if (q) {
      conditions.push('(nome LIKE ? OR bairro LIKE ?)');
      params.push(`%${q}%`, `%${q}%`);
    }

    const whereSql = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(
      `SELECT ${UBS_COLUMNS} FROM ubs ${whereSql} ORDER BY id ASC`,
      params,
    );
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

    const emailNorm = body.email ? String(body.email).trim().toLowerCase() : null;
    if (emailNorm) {
      const [existing] = await pool.execute(
        'SELECT id FROM ubs WHERE LOWER(email) = ? LIMIT 1',
        [emailNorm],
      );
      if (existing.length > 0) {
        return jsonResponse(res, { erro: 'E-mail já cadastrado.' }, 409);
      }
    }

    const senhaRaw = body.senha !== undefined && body.senha !== null ? String(body.senha) : '';
    if (senhaRaw.length > 0 && senhaRaw.length < 6) {
      return jsonResponse(res, { erro: 'A senha deve ter pelo menos 6 caracteres.' }, 400);
    }

    const codigoPublico = await generateUniqueUbsPublicCode(pool, body.nome);

    const [result] = await pool.execute(
      `INSERT INTO ubs (nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email, senha, \`nivel_permisão\`, responsavel, codigo_publico)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        String(body.nome).trim(),
        String(body.bairro).trim(),
        String(body.endereco).trim(),
        String(body.telefone).trim(),
        String(body.horario_funcionamento).trim(),
        body.imagem_url ?? null,
        isSet(body.ativa) ? toBoolInt(body.ativa, 1) : 1,
        emailNorm,
        senhaRaw.length > 0 ? hashPassword(senhaRaw) : null,
        normalizeNivel(body['nivel_permisão']),
        body.responsavel ? String(body.responsavel).trim() : null,
        codigoPublico,
      ],
    );

    const [rows] = await pool.execute(`SELECT ${UBS_COLUMNS} FROM ubs WHERE id = ?`, [
      result.insertId,
    ]);
    return jsonResponse(res, rows[0], 201);
  }

  if (method === 'PATCH' && id !== null && action === 'senha') {
    const body = getJsonBody(req);
    const senha = body.senha === undefined || body.senha === null ? '' : String(body.senha);
    if (senha.length < 6) {
      return jsonResponse(res, { erro: 'A nova senha deve ter pelo menos 6 caracteres.' }, 400);
    }

    const [currentRows] = await pool.execute('SELECT id FROM ubs WHERE id = ?', [id]);
    if (currentRows.length === 0) {
      return jsonResponse(res, { erro: 'UBS não encontrada.' }, 404);
    }

    await pool.execute('UPDATE ubs SET senha = ? WHERE id = ?', [hashPassword(senha), id]);
    return jsonResponse(res, { ok: true, mensagem: 'Senha atualizada com sucesso.' });
  }

  if (method === 'PUT' && id !== null) {
    const [currentRows] = await pool.execute('SELECT * FROM ubs WHERE id = ?', [id]);
    const atual = currentRows[0];
    if (!atual) {
      return jsonResponse(res, { erro: 'UBS não encontrada.' }, 404);
    }

    const body = getJsonBody(req);
    const ativaAtual = Number(atual.ativa);
    const nivelAtual = atual['nivel_permisão'] || 'ubs';
    const novoNivel =
      body['nivel_permisão'] !== undefined ? normalizeNivel(body['nivel_permisão']) : nivelAtual;

    await pool.execute(
      `UPDATE ubs
       SET nome = ?, bairro = ?, endereco = ?, telefone = ?, horario_funcionamento = ?, imagem_url = ?, ativa = ?, email = ?, \`nivel_permisão\` = ?, responsavel = ?
       WHERE id = ?`,
      [
        body.nome ?? atual.nome,
        body.bairro ?? atual.bairro,
        body.endereco ?? atual.endereco,
        body.telefone ?? atual.telefone,
        body.horario_funcionamento ?? atual.horario_funcionamento,
        hasKey(body, 'imagem_url') ? body.imagem_url : atual.imagem_url,
        isSet(body.ativa) ? toBoolInt(body.ativa, ativaAtual) : ativaAtual,
        hasKey(body, 'email') ? body.email : atual.email,
        novoNivel,
        hasKey(body, 'responsavel')
          ? (body.responsavel ? String(body.responsavel).trim() : null)
          : atual.responsavel,
        id,
      ],
    );

    const [rows] = await pool.execute(`SELECT ${UBS_COLUMNS} FROM ubs WHERE id = ?`, [id]);
    return jsonResponse(res, rows[0]);
  }

  if (method === 'DELETE' && id !== null) {
    const [result] = await pool.execute('DELETE FROM ubs WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return jsonResponse(res, { erro: 'UBS não encontrada.' }, 404);
    }
    return jsonResponse(res, null, 204);
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleUbsRoutes };
