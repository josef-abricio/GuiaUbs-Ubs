<?php

function handleVacinasRoutes(PDO $pdo, string $method, ?int $id): void
{
    if ($method === 'GET' && $id === null) {
        $conditions = [];
        $params = [];

        if (!empty($_GET['ubs_id'])) {
            $conditions[] = 'ubs_id = ?';
            $params[] = (int) $_GET['ubs_id'];
        }
        if (!empty($_GET['q'])) {
            $conditions[] = '(nome LIKE ? OR publico_alvo LIKE ?)';
            $like = '%' . $_GET['q'] . '%';
            $params[] = $like;
            $params[] = $like;
        }

        $whereSql = $conditions ? 'WHERE ' . implode(' AND ', $conditions) : '';
        $stmt = $pdo->prepare("SELECT * FROM vacinas {$whereSql} ORDER BY id ASC");
        $stmt->execute($params);
        jsonResponse($stmt->fetchAll());
    }

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        if (empty($body['nome'])) {
            jsonResponse(['erro' => 'nome da vacina é obrigatório.'], 400);
        }

        $stmt = $pdo->prepare("
            INSERT INTO vacinas (ubs_id, nome, disponivel, publico_alvo, data_prevista)
            VALUES (?, ?, ?, ?, ?)
        ");
        $stmt->execute([
            (int) ($body['ubs_id'] ?? 1),
            $body['nome'],
            isset($body['disponivel']) ? (int) (bool) $body['disponivel'] : 1,
            $body['publico_alvo'] ?? 'Todas as idades',
            $body['data_prevista'] ?? 'A definir',
        ]);

        $newId = (int) $pdo->lastInsertId();
        $fetch = $pdo->prepare("SELECT * FROM vacinas WHERE id = ?");
        $fetch->execute([$newId]);
        jsonResponse($fetch->fetch(), 201);
    }

    if ($method === 'PUT' && $id !== null) {
        $stmt = $pdo->prepare("SELECT * FROM vacinas WHERE id = ?");
        $stmt->execute([$id]);
        $atual = $stmt->fetch();
        if (!$atual) {
            jsonResponse(['erro' => 'Vacina não encontrada.'], 404);
        }

        $body = getJsonBody();
        $upd = $pdo->prepare("
            UPDATE vacinas
            SET nome = ?, disponivel = ?, publico_alvo = ?, data_prevista = ?
            WHERE id = ?
        ");
        $upd->execute([
            $body['nome'] ?? $atual['nome'],
            isset($body['disponivel']) ? (int) (bool) $body['disponivel'] : (int) $atual['disponivel'],
            $body['publico_alvo'] ?? $atual['publico_alvo'],
            $body['data_prevista'] ?? $atual['data_prevista'],
            $id,
        ]);

        $fetch = $pdo->prepare("SELECT * FROM vacinas WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch());
    }

    if ($method === 'DELETE' && $id !== null) {
        $stmt = $pdo->prepare("DELETE FROM vacinas WHERE id = ?");
        $stmt->execute([$id]);
        if ($stmt->rowCount() === 0) {
            jsonResponse(['erro' => 'Vacina não encontrada.'], 404);
        }
        jsonResponse(null, 204);
    }

    jsonResponse(['erro' => 'Rota ou método não suportado.'], 405);
}
