<?php

require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/helpers/http.php';
require_once __DIR__ . '/routes/ubs.php';
require_once __DIR__ . '/routes/agenda.php';
require_once __DIR__ . '/routes/medicamentos.php';
require_once __DIR__ . '/routes/vacinas.php';
require_once __DIR__ . '/routes/campanhas.php';

sendCorsHeaders();

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
if ($method === 'OPTIONS') {
    jsonResponse(null, 204);
}

$uriPath = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$scriptDir = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '')), '/');
if ($scriptDir !== '' && $scriptDir !== '/' && strpos($uriPath, $scriptDir) === 0) {
    $uriPath = substr($uriPath, strlen($scriptDir));
}

$segments = array_values(array_filter(explode('/', trim($uriPath, '/'))));

try {
    $pdo = getConnection();
    ensureSchemaAndSeed($pdo);

    if (empty($segments)) {
        jsonResponse(['status' => 'ok', 'api' => 'GuiaUBS PHP Backend']);
    }

    $resource = $segments[0];
    $id = isset($segments[1]) && is_numeric($segments[1]) ? (int) $segments[1] : null;
    $action = $segments[2] ?? null;

    switch ($resource) {
        case 'ubs':
            handleUbsRoutes($pdo, $method, $id);
            break;
        case 'especialidades':
            handleEspecialidadesRoutes($pdo, $method);
            break;
        case 'atendimentos':
            handleAtendimentosRoutes($pdo, $method, $id);
            break;
        case 'medicamentos':
            handleMedicamentosRoutes($pdo, $method, $id);
            break;
        case 'vacinas':
            handleVacinasRoutes($pdo, $method, $id);
            break;
        case 'campanhas':
            handleCampanhasRoutes($pdo, $method, $id, $action);
            break;
        default:
            jsonResponse(['erro' => 'Endpoint não encontrado.'], 404);
    }
} catch (Throwable $e) {
    jsonResponse([
        'erro' => 'Erro interno no servidor.',
        'detalhe' => $e->getMessage(),
    ], 500);
}
