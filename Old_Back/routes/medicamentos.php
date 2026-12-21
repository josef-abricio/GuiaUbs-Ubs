<?php

function handleMedicamentosRoutes(PDO $pdo, string $method, ?int $id): void
{
    if ($method === 'GET' && $id === null) {
        $conditions = [];
        $params = [];

        if (!empty($_GET['ubs_id'])) {
            $conditions[] = 'ubs_id = ?';
            $params[] = (int) $_GET['ubs_id'];
        }
        if (!empty($_GET['q'])) {
            $conditions[] = '(nome_comercial LIKE ? OR principio_ativo LIKE ?)';
            $like = '%' . $_GET['q'] . '%';
            $params[] = $like;
            $params[] = $like;
        }

        $whereSql = $conditions ? 'WHERE ' . implode(' AND ', $conditions) : '';
        $stmt = $pdo->prepare("SELECT * FROM medicamentos {$whereSql} ORDER BY id DESC");
        $stmt->execute($params);
        jsonResponse($stmt->fetchAll());
    }

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        if (empty($body['nome_comercial'])) {
            jsonResponse(['erro' => 'nome_comercial é obrigatório.'], 400);
        }

        $stmt = $pdo->prepare("
            INSERT INTO medicamentos (ubs_id, nome_comercial, status, principio_ativo, via_administracao, registro_anvisa, fabricante, lote_validade)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ");
        $stmt->execute([
            (int) ($body['ubs_id'] ?? 1),
            $body['nome_comercial'],
            $body['status'] ?? 'Disponível',
            $body['principio_ativo'] ?? null,
            $body['via_administracao'] ?? null,
            $body['registro_anvisa'] ?? null,
            $body['fabricante'] ?? null,
            $body['lote_validade'] ?? null,
        ]);

        $newId = (int) $pdo->lastInsertId();
        $fetch = $pdo->prepare("SELECT * FROM medicamentos WHERE id = ?");
        $fetch->execute([$newId]);
        jsonResponse($fetch->fetch(), 201);
    }

    if ($method === 'PUT' && $id !== null) {
        $stmt = $pdo->prepare("SELECT * FROM medicamentos WHERE id = ?");
        $stmt->execute([$id]);
        $atual = $stmt->fetch();
        if (!$atual) {
            jsonResponse(['erro' => 'Medicamento não encontrado.'], 404);
        }

        $body = getJsonBody();
        $upd = $pdo->prepare("
            UPDATE medicamentos
            SET nome_comercial = ?, status = ?, principio_ativo = ?, via_administracao = ?, registro_anvisa = ?, fabricante = ?, lote_validade = ?
            WHERE id = ?
        ");
        $upd->execute([
            $body['nome_comercial'] ?? $atual['nome_comercial'],
            $body['status'] ?? $atual['status'],
            array_key_exists('principio_ativo', $body) ? $body['principio_ativo'] : $atual['principio_ativo'],
            array_key_exists('via_administracao', $body) ? $body['via_administracao'] : $atual['via_administracao'],
            array_key_exists('registro_anvisa', $body) ? $body['registro_anvisa'] : $atual['registro_anvisa'],
            array_key_exists('fabricante', $body) ? $body['fabricante'] : $atual['fabricante'],
            array_key_exists('lote_validade', $body) ? $body['lote_validade'] : $atual['lote_validade'],
            $id,
        ]);

        $fetch = $pdo->prepare("SELECT * FROM medicamentos WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch());
    }

    if ($method === 'DELETE' && $id !== null) {
        $stmt = $pdo->prepare("DELETE FROM medicamentos WHERE id = ?");
        $stmt->execute([$id]);
        if ($stmt->rowCount() === 0) {
            jsonResponse(['erro' => 'Medicamento não encontrado.'], 404);
        }
        jsonResponse(null, 204);
    }

    jsonResponse(['erro' => 'Rota ou método não suportado.'], 405);
}
