<?php

function getConnection(): PDO
{
    static $pdo = null;

    if ($pdo !== null) {
        return $pdo;
    }

    $host = getenv('DB_HOST') ?: 'localhost';
    $dbName = getenv('DB_NAME') ?: 'guiaubs';
    $user = getenv('DB_USER') ?: 'root';
    $pass = getenv('DB_PASS') !== false ? getenv('DB_PASS') : '123';

    $dsn = "mysql:host={$host};dbname={$dbName};charset=utf8mb4";

    $pdo = new PDO($dsn, $user, $pass, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);

    return $pdo;
}

function ensureSchemaAndSeed(PDO $pdo): void
{
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS ubs (
            id INT AUTO_INCREMENT PRIMARY KEY,
            nome VARCHAR(120) NOT NULL,
            bairro VARCHAR(100) NOT NULL,
            endereco VARCHAR(255) NOT NULL,
            telefone VARCHAR(30) NOT NULL,
            horario_funcionamento VARCHAR(120) NOT NULL,
            imagem_url VARCHAR(255) NULL,
            ativa TINYINT(1) NOT NULL DEFAULT 1,
            email VARCHAR(150) NULL UNIQUE,
            senha VARCHAR(255) NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ");

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS especialidades (
            id INT AUTO_INCREMENT PRIMARY KEY,
            nome VARCHAR(100) NOT NULL UNIQUE,
            descricao VARCHAR(255) NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ");

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS atendimentos_ubs (
            id INT AUTO_INCREMENT PRIMARY KEY,
            ubs_id INT NOT NULL,
            especialidade_id INT NOT NULL,
            seg TINYINT(1) NOT NULL DEFAULT 0,
            ter TINYINT(1) NOT NULL DEFAULT 0,
            qua TINYINT(1) NOT NULL DEFAULT 0,
            qui TINYINT(1) NOT NULL DEFAULT 0,
            sex TINYINT(1) NOT NULL DEFAULT 0,
            sab TINYINT(1) NOT NULL DEFAULT 0,
            dom TINYINT(1) NOT NULL DEFAULT 0,
            CONSTRAINT fk_atend_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE,
            CONSTRAINT fk_atend_esp FOREIGN KEY (especialidade_id) REFERENCES especialidades(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ");

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS medicamentos (
            id INT AUTO_INCREMENT PRIMARY KEY,
            ubs_id INT NOT NULL,
            nome_comercial VARCHAR(150) NOT NULL,
            status VARCHAR(30) NOT NULL DEFAULT 'Disponível',
            principio_ativo VARCHAR(120) NULL,
            via_administracao VARCHAR(80) NULL,
            registro_anvisa VARCHAR(60) NULL,
            fabricante VARCHAR(120) NULL,
            lote_validade VARCHAR(100) NULL,
            CONSTRAINT fk_med_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ");

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS vacinas (
            id INT AUTO_INCREMENT PRIMARY KEY,
            ubs_id INT NOT NULL,
            nome VARCHAR(150) NOT NULL,
            disponivel TINYINT(1) NOT NULL DEFAULT 1,
            publico_alvo VARCHAR(150) NOT NULL DEFAULT 'Todas as idades',
            data_prevista VARCHAR(50) NOT NULL DEFAULT 'A definir',
            CONSTRAINT fk_vac_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ");

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS campanhas (
            id INT AUTO_INCREMENT PRIMARY KEY,
            ubs_id INT NOT NULL,
            titulo VARCHAR(150) NOT NULL,
            descricao TEXT NOT NULL,
            localizacao VARCHAR(150) NOT NULL,
            data_inicio VARCHAR(50) NULL,
            data_fim VARCHAR(50) NULL,
            imagem_url VARCHAR(255) NULL,
            publicada TINYINT(1) NOT NULL DEFAULT 0,
            CONSTRAINT fk_camp_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ");

    // Ajusta colunas criadas anteriormente com tipos incompatíveis (ex.: DATE/INT)
    $alterStatements = [
        "ALTER TABLE ubs MODIFY COLUMN endereco VARCHAR(255) NULL",
        "ALTER TABLE ubs MODIFY COLUMN telefone VARCHAR(30) NULL",
        "ALTER TABLE ubs MODIFY COLUMN horario_funcionamento VARCHAR(120) NULL",
        "ALTER TABLE ubs MODIFY COLUMN imagem_url LONGTEXT NULL",
        "ALTER TABLE medicamentos MODIFY COLUMN status VARCHAR(30) NOT NULL DEFAULT 'Disponível'",
        "ALTER TABLE medicamentos MODIFY COLUMN registro_anvisa VARCHAR(60) NULL",
        "ALTER TABLE vacinas MODIFY COLUMN data_prevista VARCHAR(50) NULL DEFAULT 'A definir'",
        "ALTER TABLE campanhas MODIFY COLUMN descricao TEXT NULL",
        "ALTER TABLE campanhas MODIFY COLUMN data_inicio VARCHAR(50) NULL",
        "ALTER TABLE campanhas MODIFY COLUMN data_fim VARCHAR(50) NULL",
        "ALTER TABLE campanhas MODIFY COLUMN publicada TINYINT(1) NOT NULL DEFAULT 0",
        "ALTER TABLE atendimentos_ubs MODIFY COLUMN atualizado_em DATETIME NULL DEFAULT CURRENT_TIMESTAMP",
    ];
    foreach ($alterStatements as $sql) {
        try {
            $pdo->exec($sql);
        } catch (Throwable $ignored) {
            // Ignora se a coluna não existir ou já estiver compatível
        }
    }

}
