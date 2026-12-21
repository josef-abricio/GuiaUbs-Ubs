<?php

function handleCampanhasRoutes(PDO $pdo, string $method, ?int $id, ?string $action): void
{
    if ($method === 'GET' && $id === null) {
        $conditions = [];
        $params = [];

        if (!empty($_GET['ubs_id'])) {
            $conditions[] = 'ubs_id = ?';
            $params[] = (int) $_GET['ubs_id'];
        }

        $whereSql = $conditions ? 'WHERE ' . implode(' AND ', $conditions) : '';
        $stmt = $pdo->prepare("SELECT * FROM campanhas {$whereSql} ORDER BY id DESC");
        $stmt->execute($params);
        jsonResponse($stmt->fetchAll());
    }

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        if (empty($body['titulo'])) {
            jsonResponse(['erro' => 'titulo da campanha é obrigatório.'], 400);
        }

        $stmt = $pdo->prepare("
            INSERT INTO campanhas (ubs_id, titulo, descricao, localizacao, data_inicio, data_fim, imagem_url, publicada)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ");
        $stmt->execute([
            (int) ($body['ubs_id'] ?? 1),
            $body['titulo'],
            $body['descricao'] ?? 'Descrição sobre a campanha.',
            $body['localizacao'] ?? 'UBS Santa Luzia',
            $body['data_inicio'] ?? null,
            $body['data_fim'] ?? null,
            $body['imagem_url'] ?? null,
            isset($body['publicada']) ? (int) (bool) $body['publicada'] : 0,
        ]);

        $newId = (int) $pdo->lastInsertId();
        $fetch = $pdo->prepare("SELECT * FROM campanhas WHERE id = ?");
        $fetch->execute([$newId]);
        jsonResponse($fetch->fetch(), 201);
    }

    if ($method === 'PATCH' && $id !== null && $action === 'publicar') {
        $stmt = $pdo->prepare("SELECT * FROM campanhas WHERE id = ?");
        $stmt->execute([$id]);
        if (!$stmt->fetch()) {
            jsonResponse(['erro' => 'Campanha não encontrada.'], 404);
        }

        $upd = $pdo->prepare("UPDATE campanhas SET publicada = 1 WHERE id = ?");
        $upd->execute([$id]);

        $fetch = $pdo->prepare("SELECT * FROM campanhas WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch());
    }

    if ($method === 'PUT' && $id !== null) {
        $stmt = $pdo->prepare("SELECT * FROM campanhas WHERE id = ?");
        $stmt->execute([$id]);
        $atual = $stmt->fetch();
        if (!$atual) {
            jsonResponse(['erro' => 'Campanha não encontrada.'], 404);
        }

        $body = getJsonBody();
        $upd = $pdo->prepare("
            UPDATE campanhas
            SET titulo = ?, descricao = ?, localizacao = ?, data_inicio = ?, data_fim = ?, imagem_url = ?, publicada = ?
            WHERE id = ?
        ");
        $upd->execute([
            $body['titulo'] ?? $atual['titulo'],
            $body['descricao'] ?? $atual['descricao'],
            $body['localizacao'] ?? $atual['localizacao'],
            array_key_exists('data_inicio', $body) ? $body['data_inicio'] : $atual['data_inicio'],
            array_key_exists('data_fim', $body) ? $body['data_fim'] : $atual['data_fim'],
            array_key_exists('imagem_url', $body) ? $body['imagem_url'] : $atual['imagem_url'],
            isset($body['publicada']) ? (int) (bool) $body['publicada'] : (int) $atual['publicada'],
            $id,
        ]);

        $fetch = $pdo->prepare("SELECT * FROM campanhas WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch());
    }

    if ($method === 'DELETE' && $id !== null) {
        $stmt = $pdo->prepare("DELETE FROM campanhas WHERE id = ?");
        $stmt->execute([$id]);
        if ($stmt->rowCount() === 0) {
            jsonResponse(['erro' => 'Campanha não encontrada.'], 404);
        }
        jsonResponse(null, 204);
    }

    jsonResponse(['erro' => 'Rota ou método não suportado.'], 405);
}
