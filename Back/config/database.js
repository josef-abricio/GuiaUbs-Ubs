const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');
const { hashPassword } = require('../helpers/auth');
const { ensureUbsPublicCodes } = require('../helpers/publicCode');

function buildSslConfig() {
  const sslEnabled = String(process.env.DB_SSL || '').toLowerCase() === 'true';
  if (!sslEnabled) return undefined;

  if (process.env.DB_SSL_CA) {
    const customCaPath = path.resolve(__dirname, '..', process.env.DB_SSL_CA);
    if (!fs.existsSync(customCaPath)) {
      throw new Error(`Arquivo DB_SSL_CA não encontrado: ${customCaPath}`);
    }
    return { ca: fs.readFileSync(customCaPath), rejectUnauthorized: true };
  }

  const defaultCaPath = path.join(__dirname, 'ca.pem');
  if (fs.existsSync(defaultCaPath)) {
    return { ca: fs.readFileSync(defaultCaPath), rejectUnauthorized: true };
  }

  return { rejectUnauthorized: true };
}

const ssl = buildSslConfig();

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  database: process.env.DB_NAME || 'guiaubs',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASS !== undefined ? process.env.DB_PASS : '123',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  charset: 'utf8mb4',
  dateStrings: true,
  ...(ssl ? { ssl } : {}),
});

const createStatements = [
  `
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
      senha VARCHAR(255) NULL,
      \`nivel_permisão\` VARCHAR(30) NOT NULL DEFAULT 'ubs',
      responsavel VARCHAR(120) NULL,
      codigo_publico VARCHAR(64) NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
  `
    CREATE TABLE IF NOT EXISTS especialidades (
      id INT AUTO_INCREMENT PRIMARY KEY,
      nome VARCHAR(100) NOT NULL UNIQUE,
      descricao VARCHAR(255) NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
  `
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
      status_atendimento VARCHAR(150) NOT NULL DEFAULT 'Atendimento normal',
      aviso_flag VARCHAR(120) NULL,
      informacoes_adicionais TEXT NULL,
      CONSTRAINT fk_atend_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE,
      CONSTRAINT fk_atend_esp FOREIGN KEY (especialidade_id) REFERENCES especialidades(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
  `
    CREATE TABLE IF NOT EXISTS medicamentos (
      id INT AUTO_INCREMENT PRIMARY KEY,
      ubs_id INT NOT NULL,
      nome_comercial VARCHAR(150) NOT NULL,
      status VARCHAR(30) NOT NULL DEFAULT 'Disponível',
      principio_ativo VARCHAR(120) NULL,
      dosagem VARCHAR(100) NULL,
      via_administracao VARCHAR(80) NULL,
      registro_anvisa VARCHAR(60) NULL,
      fabricante VARCHAR(120) NULL,
      lote_validade VARCHAR(100) NULL,
      disponibilidade_local VARCHAR(40) NOT NULL DEFAULT 'ubs',
      caf_url VARCHAR(255) NULL,
      CONSTRAINT fk_med_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
  `
    CREATE TABLE IF NOT EXISTS vacinas (
      id INT AUTO_INCREMENT PRIMARY KEY,
      ubs_id INT NOT NULL,
      nome VARCHAR(150) NOT NULL,
      disponivel TINYINT(1) NOT NULL DEFAULT 1,
      publico_alvo VARCHAR(150) NOT NULL DEFAULT 'Todas as idades',
      data_prevista VARCHAR(50) NOT NULL DEFAULT 'A definir',
      CONSTRAINT fk_vac_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
  `
    CREATE TABLE IF NOT EXISTS campanhas (
      id INT AUTO_INCREMENT PRIMARY KEY,
      ubs_id INT NOT NULL,
      titulo VARCHAR(150) NOT NULL,
      descricao TEXT NOT NULL,
      localizacao VARCHAR(150) NOT NULL,
      data_inicio VARCHAR(50) NULL,
      data_fim VARCHAR(50) NULL,
      imagem_url LONGTEXT NULL,
      publico_alvo VARCHAR(200) NULL,
      horario_realizacao VARCHAR(120) NULL,
      servicos_ofertados TEXT NULL,
      atividades_disponiveis TEXT NULL,
      categoria_flag VARCHAR(80) NULL DEFAULT 'Campanha',
      publicada TINYINT(1) NOT NULL DEFAULT 0,
      CONSTRAINT fk_camp_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
  `
    CREATE TABLE IF NOT EXISTS noticias (
      id INT AUTO_INCREMENT PRIMARY KEY,
      ubs_id INT NOT NULL,
      titulo VARCHAR(150) NOT NULL,
      resumo VARCHAR(255) NOT NULL,
      conteudo TEXT NULL,
      imagem_url LONGTEXT NULL,
      publicada TINYINT(1) NOT NULL DEFAULT 0,
      data_publicacao VARCHAR(50) NULL,
      CONSTRAINT fk_not_ubs FOREIGN KEY (ubs_id) REFERENCES ubs(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `,
];

const alterStatements = [
  'ALTER TABLE ubs MODIFY COLUMN nome VARCHAR(120) NULL',
  'ALTER TABLE ubs MODIFY COLUMN bairro VARCHAR(130) NULL',
  'ALTER TABLE ubs MODIFY COLUMN endereco VARCHAR(255) NULL',
  'ALTER TABLE ubs MODIFY COLUMN telefone VARCHAR(30) NULL',
  'ALTER TABLE ubs MODIFY COLUMN horario_funcionamento VARCHAR(120) NULL',
  'ALTER TABLE ubs MODIFY COLUMN imagem_url LONGTEXT NULL',
  'ALTER TABLE ubs MODIFY COLUMN email VARCHAR(150) NULL',
  'ALTER TABLE ubs MODIFY COLUMN senha VARCHAR(255) NULL',
  "ALTER TABLE medicamentos MODIFY COLUMN status VARCHAR(30) NOT NULL DEFAULT 'Disponível'",
  'ALTER TABLE medicamentos MODIFY COLUMN registro_anvisa VARCHAR(60) NULL',
  "ALTER TABLE vacinas MODIFY COLUMN data_prevista VARCHAR(50) NULL DEFAULT 'A definir'",
  'ALTER TABLE campanhas MODIFY COLUMN descricao TEXT NULL',
  'ALTER TABLE campanhas MODIFY COLUMN data_inicio VARCHAR(50) NULL',
  'ALTER TABLE campanhas MODIFY COLUMN data_fim VARCHAR(50) NULL',
  'ALTER TABLE campanhas MODIFY COLUMN publicada TINYINT(1) NOT NULL DEFAULT 0',
  'ALTER TABLE atendimentos_ubs MODIFY COLUMN atualizado_em DATETIME NULL DEFAULT CURRENT_TIMESTAMP',
];

async function ensureSchemaAndSeed() {
  for (const sql of createStatements) {
    await pool.query(sql);
  }

  for (const sql of alterStatements) {
    try {
      await pool.query(sql);
    } catch (ignored) {
      // Ignora se a coluna não existir ou já estiver compatível
    }
  }

  const [cols] = await pool.query('SHOW COLUMNS FROM ubs');
  const hasNivelPermisao = cols.some((c) => c.Field.toLowerCase() === 'nivel_permisão');
  if (!hasNivelPermisao) {
    await pool
      .query("ALTER TABLE ubs ADD COLUMN `nivel_permisão` VARCHAR(30) NOT NULL DEFAULT 'ubs'")
      .catch((err) => {
        if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
      });
  }
  const hasResponsavel = cols.some((c) => c.Field.toLowerCase() === 'responsavel');
  if (!hasResponsavel) {
    await pool
      .query('ALTER TABLE ubs ADD COLUMN responsavel VARCHAR(120) NULL')
      .catch((err) => {
        if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
      });
  }

  const [atendCols] = await pool.query('SHOW COLUMNS FROM atendimentos_ubs');
  const hasStatusAtend = atendCols.some((c) => c.Field.toLowerCase() === 'status_atendimento');
  if (!hasStatusAtend) {
    await pool
      .query("ALTER TABLE atendimentos_ubs ADD COLUMN status_atendimento VARCHAR(150) NOT NULL DEFAULT 'Atendimento normal'")
      .catch((err) => {
        if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
      });
  }
  const hasAvisoFlag = atendCols.some((c) => c.Field.toLowerCase() === 'aviso_flag');
  if (!hasAvisoFlag) {
    await pool
      .query('ALTER TABLE atendimentos_ubs ADD COLUMN aviso_flag VARCHAR(120) NULL')
      .catch((err) => {
        if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
      });
  }
  const hasInfoAdic = atendCols.some((c) => c.Field.toLowerCase() === 'informacoes_adicionais');
  if (!hasInfoAdic) {
    await pool
      .query('ALTER TABLE atendimentos_ubs ADD COLUMN informacoes_adicionais TEXT NULL')
      .catch((err) => {
        if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
      });
  }

  await pool.query('ALTER TABLE campanhas MODIFY COLUMN imagem_url LONGTEXT NULL').catch(() => {});
  const [campCols] = await pool.query('SHOW COLUMNS FROM campanhas');
  const campAdds = [
    ['publico_alvo', 'VARCHAR(200) NULL'],
    ['horario_realizacao', 'VARCHAR(120) NULL'],
    ['servicos_ofertados', 'TEXT NULL'],
    ['atividades_disponiveis', 'TEXT NULL'],
    ['categoria_flag', "VARCHAR(80) NULL DEFAULT 'Campanha'"],
  ];
  for (const [col, def] of campAdds) {
    if (!campCols.some((c) => c.Field.toLowerCase() === col)) {
      await pool
        .query(`ALTER TABLE campanhas ADD COLUMN ${col} ${def}`)
        .catch((err) => {
          if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
        });
    }
  }

  const [medCols] = await pool.query('SHOW COLUMNS FROM medicamentos');
  const medAdds = [
    ['dosagem', 'VARCHAR(100) NULL'],
    ['disponibilidade_local', "VARCHAR(40) NOT NULL DEFAULT 'ubs'"],
    ['caf_url', 'VARCHAR(255) NULL'],
  ];
  for (const [col, def] of medAdds) {
    if (!medCols.some((c) => c.Field.toLowerCase() === col)) {
      await pool
        .query(`ALTER TABLE medicamentos ADD COLUMN ${col} ${def}`)
        .catch((err) => {
          if (err?.code !== 'ER_DUP_FIELDNAME') throw err;
        });
    }
  }

  const [adminRows] = await pool.query(
    "SELECT id FROM ubs WHERE LOWER(`nivel_permisão`) = 'administrador' LIMIT 1",
  );
  if (adminRows.length === 0) {
    await pool.query(
      `INSERT INTO ubs (nome, bairro, endereco, telefone, horario_funcionamento, ativa, email, senha, \`nivel_permisão\`)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        'Administrador GuiaUBS',
        'Administração',
        'Secretaria Municipal de Saúde',
        '(85) 0000-0000',
        'Segunda a Sexta-feira: 8h às 17h',
        1,
        'admin@guiaubs.local',
        hashPassword('admin123'),
        'administrador',
      ],
    );
  }

  await ensureUbsPublicCodes(pool);
}

module.exports = { pool, ensureSchemaAndSeed };
