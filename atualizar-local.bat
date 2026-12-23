@echo off
setlocal
cd /d "%~dp0"
REM Baixa a versao mais recente dos tres repositorios da Receita (GitHub), reconstroi o banco e os JARs.
REM Requer internet, curl e tar (ja inclusos no Windows 10/11) e JDK 25 com JAVA_HOME.
call ambiente.bat || exit /b 1
set "ORG=ReceitaFederal"
call :baixa regime-regular calculadora-rtc-regime-regular || exit /b 1
call :baixa simples-nacional calculadora-rtc-simples-nacional || exit /b 1
call :baixa danfse calculadora-rtc-gerador-danfse || echo [aviso] DANFSe nao atualizado; seguindo com a versao atual.
if exist "calculadora\db\calculadora-pro.db" del /q "calculadora\db\calculadora-pro.db"
call construir.bat || exit /b 1
echo.
echo Atualizado. Abra o aplicativo, rode a aba Verificacao e confira a versao dos dados na barra lateral.
exit /b 0

:baixa
echo == Baixando %~2 ==
curl -L -f -s -o "%TEMP%\%~2.zip" "https://codeload.github.com/%ORG%/%~2/zip/refs/heads/main" || (echo FALHA ao baixar %~2 & exit /b 1)
if exist "%~1.novo" rmdir /s /q "%~1.novo"
mkdir "%~1.novo"
tar -xf "%TEMP%\%~2.zip" -C "%~1.novo" --strip-components=1 || (echo FALHA ao extrair %~2 & exit /b 1)
if exist "%~1" rmdir /s /q "%~1"
move "%~1.novo" "%~1" >nul
exit /b 0
