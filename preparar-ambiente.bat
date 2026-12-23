@echo off
setlocal
cd /d "%~dp0"
REM Instala o JDK 25 e o Go a partir dos instaladores colocados em "ferramentas" e define JAVA_HOME para todo o computador.
REM So e necessario na maquina que CONSTROI o programa. O aplicativo instalado ja inclui o Java e nao usa Go.
REM Arquivos esperados em ferramentas: jdk-25*.msi (ou jdk-25*.exe) e go*.windows-amd64.msi

net session >nul 2>&1
if errorlevel 1 (
  echo Solicitando permissao de administrador...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs -WorkingDirectory '%~dp0'"
  exit /b
)

set "JDK_DIR=C:\Program Files\Java\jdk-25"

echo == JDK 25 ==
call ambiente.bat >nul 2>&1 && goto jdk_pronto
set "INST="
for %%F in ("ferramentas\jdk-25*.msi") do set "INST=%%~fF"
if defined INST goto jdk_msi
for %%F in ("ferramentas\jdk-25*.exe") do set "INST=%%~fF"
if defined INST goto jdk_exe
echo [erro] Instalador do JDK 25 nao encontrado em ferramentas: jdk-25*.msi ou jdk-25*.exe
goto go

:jdk_msi
echo Instalando: %INST%
msiexec /i "%INST%" /qn /norestart ADDLOCAL=ALL INSTALLDIR="%JDK_DIR%" /l*v "%TEMP%\instalacao-jdk.log"
set "RC=%errorlevel%"
if not "%RC%"=="0" if not "%RC%"=="3010" echo [erro] A instalacao do JDK falhou com o codigo %RC%. Veja %TEMP%\instalacao-jdk.log
goto jdk_depois

:jdk_exe
echo Instalando em modo silencioso: %INST%
"%INST%" /s
set "RC=%errorlevel%"
if not "%RC%"=="0" echo [aviso] O instalador devolveu o codigo %RC%. Se nada foi instalado, execute-o manualmente.
goto jdk_depois

:jdk_depois
call ambiente.bat >nul 2>&1
if not defined JAVA_HOME (
  echo [erro] O JDK 25 nao foi encontrado depois da instalacao.
  goto go
)

:jdk_pronto
REM define JAVA_HOME para todo o computador, corrigindo valores antigos ou errados
setx JAVA_HOME "%JAVA_HOME%" /M >nul
echo JAVA_HOME ^(computador^) = %JAVA_HOME%

:go
echo.
echo == Go ==
where go >nul 2>nul && goto go_ok
if exist "%ProgramFiles%\Go\bin\go.exe" goto go_ok
set "GOINST="
for %%F in ("ferramentas\go*.windows-amd64.msi") do set "GOINST=%%~fF"
if not defined GOINST (
  echo [aviso] Instalador do Go nao encontrado em ferramentas: go*.windows-amd64.msi
  echo         Sem o Go, o DANFSe no navegador nao e gerado; o restante funciona.
  goto fim
)
echo Instalando: %GOINST%
msiexec /i "%GOINST%" /qn /norestart /l*v "%TEMP%\instalacao-go.log"
set "RC=%errorlevel%"
if not "%RC%"=="0" if not "%RC%"=="3010" echo [erro] A instalacao do Go falhou com o codigo %RC%. Veja %TEMP%\instalacao-go.log
goto fim

:go_ok
echo Go ja instalado.

:fim
echo.
echo == Conferencia ==
call ambiente.bat
if exist "%ProgramFiles%\Go\bin\go.exe" "%ProgramFiles%\Go\bin\go.exe" version
echo.
echo Pronto. Abra um NOVO terminal para que o JAVA_HOME novo seja reconhecido.
pause
exit /b 0
