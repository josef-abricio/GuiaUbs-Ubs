require('dotenv').config({ path: require('path').join(__dirname, '.env') });

const express = require('express');
const { pool, ensureSchemaAndSeed } = require('./config/database');
const { sendCorsHeaders, jsonResponse } = require('./helpers/http');
const { handleUbsRoutes } = require('./routes/ubs');
const { handleEspecialidadesRoutes, handleAtendimentosRoutes } = require('./routes/agenda');
const { handleMedicamentosRoutes } = require('./routes/medicamentos');
const { handleVacinasRoutes } = require('./routes/vacinas');
const { handleCampanhasRoutes } = require('./routes/campanhas');
const { handleNoticiasRoutes } = require('./routes/noticias');
const { handleAuthRoutes } = require('./routes/auth');

const app = express();

let schemaReady = null;

function initSchema() {
  if (!schemaReady) {
    schemaReady = ensureSchemaAndSeed().catch((err) => {
      schemaReady = null;
      throw err;
    });
  }
  return schemaReady;
}

app.disable('x-powered-by');
app.use(sendCorsHeaders);
app.use(express.json({ limit: '25mb' }));

app.use(async (req, res) => {
  try {
    await initSchema();

    const method = (req.method || 'GET').toUpperCase();
    const segments = req.path.split('/').filter(Boolean);
    const resource = segments[0] || null;
    const idSegment = segments[1];
    const id =
      idSegment !== undefined && /^\d+$/.test(idSegment) ? parseInt(idSegment, 10) : null;
    const action = segments[2] || null;

    if (segments.length === 0) {
      return jsonResponse(res, { status: 'ok', api: 'GuiaUBS Node.js Backend' });
    }

    switch (resource) {
      case 'health': {
        if (method !== 'GET') {
          return jsonResponse(res, { erro: 'Método não suportado.' }, 405);
        }
        await pool.query('SELECT 1');
        return jsonResponse(res, { status: 'ok', database: 'connected' });
      }
      case 'auth':
        return await handleAuthRoutes(req, res, method, segments[1] || null);
      case 'ubs':
        return await handleUbsRoutes(req, res, method, id, action, idSegment || null);
      case 'especialidades':
        return await handleEspecialidadesRoutes(req, res, method);
      case 'atendimentos':
        return await handleAtendimentosRoutes(req, res, method, id);
      case 'medicamentos':
        return await handleMedicamentosRoutes(req, res, method, id);
      case 'vacinas':
        return await handleVacinasRoutes(req, res, method, id);
      case 'campanhas':
        return await handleCampanhasRoutes(req, res, method, id, action);
      case 'noticias':
        return await handleNoticiasRoutes(req, res, method, id);
      default:
        return jsonResponse(res, { erro: 'Endpoint não encontrado.' }, 404);
    }
  } catch (err) {
    console.error(err);
    if (res.headersSent) return;
    return jsonResponse(
      res,
      { erro: 'Erro interno no servidor.', detalhe: err.message },
      500,
    );
  }
});

app.use((err, req, res, next) => {
  if (res.headersSent) return next(err);
  if (err && (err.type === 'entity.parse.failed' || err instanceof SyntaxError)) {
    return jsonResponse(res, { erro: 'JSON inválido.' }, 400);
  }
  if (err && err.type === 'entity.too.large') {
    return jsonResponse(res, { erro: 'Corpo da requisição muito grande.' }, 413);
  }
  console.error(err);
  return jsonResponse(
    res,
    { erro: 'Erro interno no servidor.', detalhe: err.message },
    500,
  );
});

const port = Number(process.env.PORT || 8000);
const host = process.env.HOST || '0.0.0.0';

app.listen(port, host, () => {
  console.log(`Servidor Node.js GuiaUBS em http://${host}:${port}`);
});

process.on('SIGINT', async () => {
  try {
    await pool.end();
  } finally {
    process.exit(0);
  }
});
