@echo off
setlocal
cd /d "%~dp0"
REM Gera dist\app\CalculadoraRTC (aplicativo com Java embutido) e, se o Inno Setup estiver instalado, o instalador .exe
if "%JAVA_HOME%"=="" (echo Defina JAVA_HOME com a pasta do JDK 25. & exit /b 1)
set "PATH=%JAVA_HOME%\bin;%PATH%"
if not exist bin\api-regime-geral.jar call construir.bat
if not exist bin\api-regime-geral.jar (echo Faltam os JARs em bin\. Rode construir.bat. & exit /b 1)
if not exist bin\api-simples-nacional.jar (echo Falta bin\api-simples-nacional.jar. & exit /b 1)
if not exist calculadora\db\calculadora-pro.db (echo Falta calculadora\db\calculadora-pro.db. & exit /b 1)

if exist dist rmdir /s /q dist
mkdir dist\classes dist\input
echo == Compilando o launcher ==
javac -encoding UTF-8 -d dist\classes Launcher.java || exit /b 1
jar --create --file dist\input\launcher.jar --main-class Launcher -C dist\classes . || exit /b 1

echo == Criando o Java embutido ==
if "%MODULOS%"=="" set "MODULOS=java.base,java.logging,java.xml,java.naming,java.desktop,java.management,java.security.jgss,java.instrument,java.sql,java.net.http,java.prefs,jdk.unsupported"
jlink --add-modules %MODULOS% --strip-debug --no-header-files --no-man-pages --compress zip-6 --output dist\runtime || exit /b 1

echo == Gerando o aplicativo ==
set "ICONE="
if exist recursos\icone.ico set "ICONE=--icon recursos\icone.ico"
jpackage --type app-image --name CalculadoraRTC --input dist\input --main-jar launcher.jar --main-class Launcher --runtime-image dist\runtime --dest dist\app --java-options "-Dapp.home=$APPDIR" %ICONE% || exit /b 1

REM Recursos copiados depois do jpackage para nao entrarem no classpath
set "APP=dist\app\CalculadoraRTC\app"
xcopy /e /i /y bin "%APP%\bin" >nul
xcopy /e /i /y web "%APP%\web" >nul
xcopy /e /i /y calculadora "%APP%\calculadora" >nul
xcopy /e /i /y config "%APP%\config" >nul
mkdir "%APP%\licencas"
for %%d in (regime-regular simples-nacional danfse) do if exist "%%d\LICENSE" copy /y "%%d\LICENSE" "%APP%\licencas\LICENSE-%%d.txt" >nul

if defined CERT_PFX call assinar.bat app || exit /b 1
echo == Instalador ==
where iscc >nul 2>nul
if errorlevel 1 (
  echo [aviso] Inno Setup nao encontrado. Aplicativo pronto em dist\app\CalculadoraRTC ^(funciona sem instalar^).
  echo Para gerar o Setup.exe instale o Inno Setup 6 e rode: iscc instalador.iss
  exit /b 0
)
iscc instalador.iss || exit /b 1
if defined CERT_PFX call assinar.bat setup || exit /b 1
echo Pronto: dist\Instalador-CalculadoraRTC.exe
