const { pool } = require('../config/database');
const { jsonResponse, getJsonBody, isEmpty } = require('../helpers/http');
const { hashPassword, verifyPassword } = require('../helpers/auth');

const PUBLIC_COLUMNS =
  'id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email';

function normalizeEmail(value) {
  return String(value ?? '').trim().toLowerCase();
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

async function handleAuthRoutes(req, res, method, action) {
  if (method === 'POST' && action === 'login') {
    const body = getJsonBody(req);
    const email = normalizeEmail(body.email);
    const senha = body.senha === undefined || body.senha === null ? '' : String(body.senha);

    if (isEmpty(email) || isEmpty(senha)) {
      return jsonResponse(res, { erro: 'Informe e-mail e senha.' }, 400);
    }

    const [rows] = await pool.execute(
      `SELECT ${PUBLIC_COLUMNS}, senha FROM ubs WHERE LOWER(email) = ? LIMIT 1`,
      [email],
    );
    const ubs = rows[0];

    if (!ubs || !verifyPassword(senha, ubs.senha)) {
      return jsonResponse(res, { erro: 'E-mail ou senha inválidos.' }, 401);
    }

    if (Number(ubs.ativa) !== 1) {
      return jsonResponse(res, { erro: 'Unidade inativa. Procure o administrador.' }, 403);
    }

    delete ubs.senha;
    return jsonResponse(res, ubs);
  }

  if (method === 'POST' && action === 'register') {
    const body = getJsonBody(req);
    const nome = String(body.nome ?? '').trim();
    const bairro = String(body.bairro ?? '').trim();
    const endereco = String(body.endereco ?? '').trim();
    const telefone = String(body.telefone ?? '').trim();
    const horario = String(body.horario_funcionamento ?? '').trim();
    const email = normalizeEmail(body.email);
    const senha = body.senha === undefined || body.senha === null ? '' : String(body.senha);
    const imagemUrl = body.imagem_url ?? null;

    if (
      isEmpty(nome) ||
      isEmpty(bairro) ||
      isEmpty(endereco) ||
      isEmpty(telefone) ||
      isEmpty(horario) ||
      isEmpty(email) ||
      isEmpty(senha)
    ) {
      return jsonResponse(
        res,
        { erro: 'Preencha todos os campos obrigatórios da UBS.' },
        400,
      );
    }

    if (!isValidEmail(email) || email.length > 150) {
      return jsonResponse(res, { erro: 'Informe um e-mail válido.' }, 400);
    }

    if (senha.length < 6) {
      return jsonResponse(
        res,
        { erro: 'A senha deve ter pelo menos 6 caracteres.' },
        400,
      );
    }

    if (
      nome.length > 120 ||
      bairro.length > 130 ||
      endereco.length > 255 ||
      telefone.length > 30 ||
      horario.length > 120
    ) {
      return jsonResponse(
        res,
        { erro: 'Algum campo excede o tamanho máximo permitido.' },
        400,
      );
    }

    const [existing] = await pool.execute(
      'SELECT id FROM ubs WHERE LOWER(email) = ? LIMIT 1',
      [email],
    );
    if (existing.length > 0) {
      return jsonResponse(res, { erro: 'E-mail já cadastrado.' }, 409);
    }

    try {
      const [result] = await pool.execute(
        `INSERT INTO ubs
           (nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email, senha)
         VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?)`,
        [nome, bairro, endereco, telefone, horario, imagemUrl, email, hashPassword(senha)],
      );

      const [rows] = await pool.execute(
        `SELECT ${PUBLIC_COLUMNS} FROM ubs WHERE id = ?`,
        [result.insertId],
      );
      return jsonResponse(res, rows[0], 201);
    } catch (err) {
      if (err && err.code === 'ER_DUP_ENTRY') {
        return jsonResponse(res, { erro: 'E-mail já cadastrado.' }, 409);
      }
      throw err;
    }
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleAuthRoutes };
