const { pool } = require('../config/database');
const { jsonResponse, getJsonBody, isEmpty } = require('../helpers/http');
const { hashPassword, verifyPassword } = require('../helpers/auth');

const PUBLIC_COLUMNS =
  'id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email, `nivel_permisão`, responsavel';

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
    return jsonResponse(
      res,
      { erro: 'Cadastro público desativado. Solicite ao administrador.' },
      403,
    );
  }

  return jsonResponse(res, { erro: 'Rota ou método não suportado.' }, 405);
}

module.exports = { handleAuthRoutes };
