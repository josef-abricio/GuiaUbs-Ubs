<?php

function handleUbsRoutes(PDO $pdo, string $method, ?int $id): void
{
    if ($method === 'GET' && $id === null) {
        $stmt = $pdo->query("
            SELECT id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email
            FROM ubs
            ORDER BY id ASC
        ");
        jsonResponse($stmt->fetchAll());
    }

    if ($method === 'GET' && $id !== null) {
        $stmt = $pdo->prepare("
            SELECT id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email
            FROM ubs
            WHERE id = ?
        ");
        $stmt->execute([$id]);
        $ubs = $stmt->fetch();
        if (!$ubs) {
            jsonResponse(['erro' => 'UBS não encontrada.'], 404);
        }
        jsonResponse($ubs);
    }

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        $required = ['nome', 'bairro', 'endereco', 'telefone', 'horario_funcionamento'];
        foreach ($required as $field) {
            if (empty($body[$field])) {
                jsonResponse([
                    'erro' => 'Campos obrigatórios: nome, bairro, endereco, telefone, horario_funcionamento.',
                ], 400);
            }
        }

        $stmt = $pdo->prepare("
            INSERT INTO ubs (nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ");
        $stmt->execute([
            $body['nome'],
            $body['bairro'],
            $body['endereco'],
            $body['telefone'],
            $body['horario_funcionamento'],
            $body['imagem_url'] ?? null,
            isset($body['ativa']) ? (int) (bool) $body['ativa'] : 1,
            $body['email'] ?? null,
        ]);

        $newId = (int) $pdo->lastInsertId();
        $fetch = $pdo->prepare("SELECT id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email FROM ubs WHERE id = ?");
        $fetch->execute([$newId]);
        jsonResponse($fetch->fetch(), 201);
    }

    if ($method === 'PUT' && $id !== null) {
        $stmt = $pdo->prepare("SELECT * FROM ubs WHERE id = ?");
        $stmt->execute([$id]);
        $atual = $stmt->fetch();
        if (!$atual) {
            jsonResponse(['erro' => 'UBS não encontrada.'], 404);
        }

        $body = getJsonBody();
        $upd = $pdo->prepare("
            UPDATE ubs
            SET nome = ?, bairro = ?, endereco = ?, telefone = ?, horario_funcionamento = ?, imagem_url = ?, ativa = ?
            WHERE id = ?
        ");
        $upd->execute([
            $body['nome'] ?? $atual['nome'],
            $body['bairro'] ?? $atual['bairro'],
            $body['endereco'] ?? $atual['endereco'],
            $body['telefone'] ?? $atual['telefone'],
            $body['horario_funcionamento'] ?? $atual['horario_funcionamento'],
            array_key_exists('imagem_url', $body) ? $body['imagem_url'] : $atual['imagem_url'],
            isset($body['ativa']) ? (int) (bool) $body['ativa'] : (int) $atual['ativa'],
            $id,
        ]);

        $fetch = $pdo->prepare("SELECT id, nome, bairro, endereco, telefone, horario_funcionamento, imagem_url, ativa, email FROM ubs WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch());
    }

    jsonResponse(['erro' => 'Rota ou método não suportado.'], 405);
}
