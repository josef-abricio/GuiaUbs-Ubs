function sendCorsHeaders(req, res, next) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, PATCH, DELETE, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }

  return next();
}

function jsonResponse(res, data, status = 200) {
  if (status === 204) {
    return res.status(204).end();
  }
  return res.status(status).json(data);
}

function getJsonBody(req) {
  const body = req.body;
  return body && typeof body === 'object' && !Array.isArray(body) ? body : {};
}

// Equivalente ao empty() do PHP
function isEmpty(value) {
  if (value === undefined || value === null || value === false) return true;
  if (value === '' || value === 0 || value === '0') return true;
  if (Array.isArray(value) && value.length === 0) return true;
  return false;
}

// Equivalente ao isset() do PHP
function isSet(value) {
  return value !== undefined && value !== null;
}

function hasKey(obj, key) {
  return Object.prototype.hasOwnProperty.call(obj, key);
}

// Equivalente a (bool) do PHP
function toBool(value) {
  if (value === undefined || value === null || value === false) return false;
  if (value === '' || value === 0 || value === '0') return false;
  if (Array.isArray(value) && value.length === 0) return false;
  return true;
}

function toBoolInt(value, fallback) {
  if (!isSet(value)) return fallback;
  return toBool(value) ? 1 : 0;
}

// Equivalente a (int) do PHP
function toInt(value, fallback) {
  if (!isSet(value)) return fallback;
  const parsed = parseInt(value, 10);
  return Number.isNaN(parsed) ? 0 : parsed;
}

module.exports = {
  sendCorsHeaders,
  jsonResponse,
  getJsonBody,
  isEmpty,
  isSet,
  hasKey,
  toBool,
  toBoolInt,
  toInt,
};
