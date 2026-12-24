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

const UBS_COLUMNS =
  'id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email, `nivel_permisão`, responsavel';

function normalizeNivel(nivel) {
  const val = String(nivel ?? 'ubs').trim().toLowerCase();
  return val === 'administrador' ? 'administrador' : 'ubs';
}

async function handleUbsRoutes(req, res, method, id, action = null) {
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

    const [result] = await pool.execute(
      `INSERT INTO ubs (nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email, senha, \`nivel_permisão\`, responsavel)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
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
