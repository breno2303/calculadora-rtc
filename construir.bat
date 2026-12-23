@echo off
setlocal
cd /d "%~dp0"
call ambiente.bat || exit /b 1

REM Localiza cada repositorio: a propria pasta ou a subpasta (zip extraido em duplicidade)
call :achar RR regime-regular mvnw.cmd
call :achar SN simples-nacional mvnw.cmd
call :achar DF danfse go.mod
echo Regime regular : %RR%
echo Simples        : %SN%
echo DANFSe         : %DF%
if not exist "%RR%\mvnw.cmd" (echo ERRO: mvnw.cmd nao encontrado em "%RR%" & exit /b 1)
if not exist "%SN%\mvnw.cmd" (echo ERRO: mvnw.cmd nao encontrado em "%SN%" & exit /b 1)

if not exist bin mkdir bin
if not exist calculadora\db mkdir calculadora\db

if not exist "%RR%\calculadora\db\calculadora-pro.db" (
  echo == Gerando banco SQLite ==
  if not exist "%RR%\calculadora\db" mkdir "%RR%\calculadora\db"
  pushd "%RR%"
  call mvnw.cmd flyway:migrate -Dflyway.configFiles=flyway\flyway-pro.conf --batch-mode --errors
  if errorlevel 1 (popd & echo FALHA ao gerar o banco & exit /b 1)
  popd
)
copy /y "%RR%\calculadora\db\calculadora-pro.db" calculadora\db\ >nul

echo == Compilando regime-regular ==
pushd "%RR%"
call mvnw.cmd clean package -DskipTests --batch-mode
if errorlevel 1 (popd & echo FALHA no build do regime-regular & exit /b 1)
popd
copy /y "%RR%\target\api-regime-geral.jar" bin\ >nul

echo == Compilando simples-nacional ==
pushd "%SN%"
call mvnw.cmd clean package -DskipTests --batch-mode
if errorlevel 1 (popd & echo FALHA no build do simples-nacional & exit /b 1)
popd
copy /y "%SN%\target\api-simples-nacional.jar" bin\ >nul

echo == DANFSe (WASM) ==
where go >nul 2>nul
if errorlevel 1 (echo [aviso] Go nao encontrado: pulando o DANFSe. & goto fim)
if not exist "%DF%\go.mod" (echo [aviso] Repositorio danfse nao encontrado: pulando. & goto fim)
if not exist web\wasm mkdir web\wasm
pushd "%DF%"
set GOOS=js
set GOARCH=wasm
set CGO_ENABLED=0
go build -ldflags="-s -w" -o "%~dp0web\wasm\danfse.wasm" .\cmd\danfse-wasm
set GOOS=
set GOARCH=
for /f "delims=" %%i in ('go env GOROOT') do set GR=%%i
if exist "%GR%\lib\wasm\wasm_exec.js" copy /y "%GR%\lib\wasm\wasm_exec.js" "%~dp0web\wasm\" >nul
if exist "%GR%\misc\wasm\wasm_exec.js" copy /y "%GR%\misc\wasm\wasm_exec.js" "%~dp0web\wasm\" >nul
popd

:fim
echo.
echo Concluido. Rode iniciar.bat
exit /b 0

:achar
set "%~1=%~2"
if exist "%~2\%~3" exit /b 0
for /d %%d in ("%~2\*") do if exist "%%d\%~3" set "%~1=%%d"
exit /b 0
