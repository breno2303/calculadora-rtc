@echo off
setlocal
cd /d "%~dp0"
REM Gera dist\app\CalculadoraRTC (aplicativo com Java embutido) e, se o Inno Setup estiver instalado, o instalador .exe
call ambiente.bat || exit /b 1
set "PATH=%JAVA_HOME%\bin;%PATH%"
if not exist bin\api-regime-geral.jar call construir.bat
if not exist bin\api-regime-geral.jar (echo Faltam os JARs em bin\. Rode construir.bat. & exit /b 1)
if not exist bin\api-simples-nacional.jar (echo Falta bin\api-simples-nacional.jar. & exit /b 1)
if not exist calculadora\db\calculadora-pro.db (echo Falta calculadora\db\calculadora-pro.db. & exit /b 1)
REM O DANFSe no navegador precisa do WASM, gerado com o Go. Sem ele a aba DANFSe fica indisponivel para o usuario.
if not defined SEM_DANFSE if not exist web\wasm\danfse.wasm (echo ERRO: web\wasm\danfse.wasm nao existe. Instale o Go e rode construir.bat, ou defina SEM_DANFSE=1 para empacotar sem o DANFSe. & exit /b 1)
if not defined SEM_DANFSE if not exist web\wasm\wasm_exec.js (echo ERRO: web\wasm\wasm_exec.js nao existe. Rode construir.bat com o Go instalado. & exit /b 1)

if exist dist rmdir /s /q dist
mkdir dist\classes dist\input
echo == Compilando o launcher ==
javac -encoding UTF-8 -d dist\classes Launcher.java || exit /b 1
jar --create --file dist\input\launcher.jar --main-class Launcher -C dist\classes . || exit /b 1


echo == Criando o Java embutido ==

setlocal EnableDelayedExpansion

if not "%MODULOS%"=="" goto modulos_ok

REM Lista de modulos disponiveis no JDK
"%JAVA_HOME%\bin\java.exe" --list-modules > dist\modulos-disponiveis.txt

REM Modulos obrigatorios para o funcionamento do aplicativo
set "MODULOS=java.base,jdk.httpserver"

REM Adiciona os modulos disponiveis no JDK
for %%M in (
    java.logging
    java.xml
    java.naming
    java.desktop
    java.management
    java.security.jgss
    java.security.sasl
    java.instrument
    java.sql
    java.net.http
    java.prefs
    java.compiler
    java.rmi
    java.scripting
    jdk.unsupported
    jdk.management
    jdk.management.agent
    jdk.net
    jdk.zipfs
    jdk.naming.dns
    jdk.jfr
    jdk.localedata
) do (
    findstr /b /c:"%%M@" dist\modulos-disponiveis.txt >nul
    if !errorlevel! equ 0 (
        set "MODULOS=!MODULOS!,%%M"
    )
)

REM Adiciona as dependencias identificadas pelo jdeps
for /f "delims=" %%M in ('jdeps --print-module-deps --ignore-missing-deps dist\input\launcher.jar 2^>nul') do (
    set "MODULOS=!MODULOS!,%%M"
)

:modulos_ok
echo Modulos do Java embutido: !MODULOS!

jlink --add-modules !MODULOS! --strip-debug --no-header-files --no-man-pages --compress zip-6 --output dist\runtime || exit /b 1

endlocal

echo == Gerando o aplicativo ==
set "ICONE="
set "CONSOLE="
if defined DEBUG_CONSOLE set "CONSOLE=--win-console"
if exist recursos\icone.ico set "ICONE=--icon recursos\icone.ico"
jpackage --type app-image --name CalculadoraRTC --input dist\input --main-jar launcher.jar --main-class Launcher --runtime-image dist\runtime --dest dist\app --java-options "-Dapp.home=$APPDIR" %ICONE% %CONSOLE% || exit /b 1

REM Ferramenta de suporte: o usuario pode rodar diagnostico.bat e enviar o relatorio
copy /y diagnostico.bat "dist\app\CalculadoraRTC\" >nul
copy /y diagnostico.ps1 "dist\app\CalculadoraRTC\" >nul
REM Recursos copiados depois do jpackage para nao entrarem no classpath
set "APP=dist\app\CalculadoraRTC\app"
xcopy /e /i /y bin "%APP%\bin" >nul
xcopy /e /i /y web "%APP%\web" >nul
xcopy /e /i /y calculadora "%APP%\calculadora" >nul
xcopy /e /i /y config "%APP%\config" >nul
REM Versao instalada: sem os botoes "Preencher exemplo" (so existem para testes internos)
echo {"botoesExemplo": false}> "%APP%\config\recursos.json"
mkdir "%APP%\licencas"
for %%d in (regime-regular simples-nacional danfse) do if exist "%%d\LICENSE" copy /y "%%d\LICENSE" "%APP%\licencas\LICENSE-%%d.txt" >nul

REM Manifesto de integridade: o aplicativo recusa subir as APIs se bin, web ou launcher.jar forem alterados depois da instalacao
"%JAVA_HOME%\bin\java.exe" -cp dist\input\launcher.jar Launcher gerar-integridade "%APP%" || exit /b 1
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
powershell -NoProfile -Command "$h=(Get-FileHash dist\Instalador-CalculadoraRTC.exe -Algorithm SHA256).Hash.ToLower(); \"$h  Instalador-CalculadoraRTC.exe\" | Set-Content dist\SHA256SUMS.txt -Encoding ascii" || exit /b 1
echo Pronto: dist\Instalador-CalculadoraRTC.exe
echo SHA-256 em dist\SHA256SUMS.txt (publique junto com o instalador)
