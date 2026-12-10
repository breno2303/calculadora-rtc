@echo off
setlocal
REM Uso: assinar.bat app | setup
REM Requer o Windows SDK (signtool) no PATH e um certificado de assinatura de código (.pfx).
REM Defina antes: set CERT_PFX=C:\caminho\certificado.pfx   e   set CERT_SENHA=senha
if "%CERT_PFX%"=="" (echo Defina CERT_PFX e CERT_SENHA para assinar. & exit /b 1)
set "TS=http://timestamp.digicert.com"
if /i "%~1"=="app" set "ALVO=dist\app\CalculadoraRTC\CalculadoraRTC.exe"
if /i "%~1"=="setup" set "ALVO=dist\Instalador-CalculadoraRTC.exe"
if not defined ALVO (echo Use: assinar.bat app ^| setup & exit /b 1)
signtool sign /f "%CERT_PFX%" /p "%CERT_SENHA%" /fd SHA256 /tr %TS% /td SHA256 /d "Calculadora da Reforma Tributaria" "%ALVO%" || exit /b 1
signtool verify /pa "%ALVO%" || exit /b 1
echo Assinado: %ALVO%
