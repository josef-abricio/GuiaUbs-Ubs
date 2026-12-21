<?php

function handleEspecialidadesRoutes(PDO $pdo, string $method): void
{
    if ($method === 'GET') {
        $stmt = $pdo->query("SELECT id, nome, descricao FROM especialidades ORDER BY nome ASC");
        jsonResponse($stmt->fetchAll());
    }

    if ($method === 'POST') {
        $body = getJsonBody();
        if (empty($body['nome']) || empty($body['descricao'])) {
            jsonResponse(['erro' => 'Informe nome e descricao da especialidade.'], 400);
        }
        $stmt = $pdo->prepare("INSERT INTO especialidades (nome, descricao) VALUES (?, ?)");
        $stmt->execute([$body['nome'], $body['descricao']]);
        $id = (int) $pdo->lastInsertId();
        $fetch = $pdo->prepare("SELECT id, nome, descricao FROM especialidades WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch(), 201);
    }

    jsonResponse(['erro' => 'Método não suportado.'], 405);
}

function handleAtendimentosRoutes(PDO $pdo, string $method, ?int $id): void
{
    if ($method === 'GET' && $id === null) {
        $conditions = [];
        $params = [];

        if (!empty($_GET['ubs_id'])) {
            $conditions[] = 'a.ubs_id = ?';
            $params[] = (int) $_GET['ubs_id'];
        }
        if (!empty($_GET['q'])) {
            $conditions[] = '(e.nome LIKE ? OR e.descricao LIKE ?)';
            $like = '%' . $_GET['q'] . '%';
            $params[] = $like;
            $params[] = $like;
        }

        $whereSql = $conditions ? 'WHERE ' . implode(' AND ', $conditions) : '';
        $sql = "
            SELECT
                a.id, a.ubs_id, a.especialidade_id,
                a.seg, a.ter, a.qua, a.qui, a.sex, a.sab, a.dom,
                e.nome AS especialidade_nome,
                e.descricao AS especialidade_descricao
            FROM atendimentos_ubs a
            INNER JOIN especialidades e ON e.id = a.especialidade_id
            {$whereSql}
            ORDER BY a.id ASC
        ";

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        jsonResponse($stmt->fetchAll());
    }

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        $ubsId = (int) ($body['ubs_id'] ?? 1);
        $espId = (int) ($body['especialidade_id'] ?? 0);

        if ($espId <= 0) {
            jsonResponse(['erro' => 'especialidade_id é obrigatório.'], 400);
        }

        $days = [
            (int) !empty($body['seg']),
            (int) !empty($body['ter']),
            (int) !empty($body['qua']),
            (int) !empty($body['qui']),
            (int) !empty($body['sex']),
            (int) !empty($body['sab']),
            (int) !empty($body['dom']),
        ];

        $check = $pdo->prepare("SELECT id FROM atendimentos_ubs WHERE ubs_id = ? AND especialidade_id = ?");
        $check->execute([$ubsId, $espId]);
        $existingId = $check->fetchColumn();

        if ($existingId) {
            $upd = $pdo->prepare("
                UPDATE atendimentos_ubs
                SET seg = ?, ter = ?, qua = ?, qui = ?, sex = ?, sab = ?, dom = ?
                WHERE id = ?
            ");
            $upd->execute([...$days, $existingId]);
            $targetId = (int) $existingId;
            $status = 200;
        } else {
            $ins = $pdo->prepare("
                INSERT INTO atendimentos_ubs (ubs_id, especialidade_id, seg, ter, qua, qui, sex, sab, dom)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            ");
            $ins->execute([$ubsId, $espId, ...$days]);
            $targetId = (int) $pdo->lastInsertId();
            $status = 201;
        }

        $fetch = $pdo->prepare("
            SELECT a.*, e.nome AS especialidade_nome, e.descricao AS especialidade_descricao
            FROM atendimentos_ubs a
            INNER JOIN especialidades e ON e.id = a.especialidade_id
            WHERE a.id = ?
        ");
        $fetch->execute([$targetId]);
        jsonResponse($fetch->fetch(), $status);
    }

    if ($method === 'PUT' && $id !== null) {
        $stmt = $pdo->prepare("SELECT * FROM atendimentos_ubs WHERE id = ?");
        $stmt->execute([$id]);
        $atual = $stmt->fetch();
        if (!$atual) {
            jsonResponse(['erro' => 'Atendimento não encontrado.'], 404);
        }

        $body = getJsonBody();
        $upd = $pdo->prepare("
            UPDATE atendimentos_ubs
            SET seg = ?, ter = ?, qua = ?, qui = ?, sex = ?, sab = ?, dom = ?
            WHERE id = ?
        ");
        $upd->execute([
            isset($body['seg']) ? (int) (bool) $body['seg'] : (int) $atual['seg'],
            isset($body['ter']) ? (int) (bool) $body['ter'] : (int) $atual['ter'],
            isset($body['qua']) ? (int) (bool) $body['qua'] : (int) $atual['qua'],
            isset($body['qui']) ? (int) (bool) $body['qui'] : (int) $atual['qui'],
            isset($body['sex']) ? (int) (bool) $body['sex'] : (int) $atual['sex'],
            isset($body['sab']) ? (int) (bool) $body['sab'] : (int) $atual['sab'],
            isset($body['dom']) ? (int) (bool) $body['dom'] : (int) $atual['dom'],
            $id,
        ]);

        $fetch = $pdo->prepare("SELECT * FROM atendimentos_ubs WHERE id = ?");
        $fetch->execute([$id]);
        jsonResponse($fetch->fetch());
    }

    if ($method === 'DELETE' && $id !== null) {
        $stmt = $pdo->prepare("DELETE FROM atendimentos_ubs WHERE id = ?");
        $stmt->execute([$id]);
        if ($stmt->rowCount() === 0) {
            jsonResponse(['erro' => 'Atendimento não encontrado.'], 404);
        }
        jsonResponse(null, 204);
    }

    jsonResponse(['erro' => 'Rota ou método não suportado.'], 405);
}
