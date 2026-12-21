@echo off
cd /d "%~dp0"
if not exist node_modules (
  echo Instalando dependencias do backend Node.js...
  call npm install
  if errorlevel 1 (
    echo Falha ao instalar dependencias.
    exit /b 1
  )
)
echo Iniciando servidor Node.js GuiaUBS em http://0.0.0.0:8000 ...
node "%~dp0index.js"
