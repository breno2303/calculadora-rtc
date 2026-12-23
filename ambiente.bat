@echo off
REM ambiente.bat - ajusta JAVA_HOME e PATH somente nesta janela (nao altera o Windows).
REM Chamado por construir.bat, empacotar.bat e atualizar-local.bat. Uso: call ambiente.bat
REM Devolve erro 1 se nao houver um JDK 25 utilizavel.

REM 1) normaliza um JAVA_HOME ja definido: remove aspas, "\bin" e "\" no fim
if defined JAVA_HOME set "JAVA_HOME=%JAVA_HOME:"=%"
if defined JAVA_HOME if /i "%JAVA_HOME:~-4%"=="\bin" set "JAVA_HOME=%JAVA_HOME:~0,-4%"
if defined JAVA_HOME if "%JAVA_HOME:~-1%"=="\" set "JAVA_HOME=%JAVA_HOME:~0,-1%"

REM 2) o JAVA_HOME atual serve? Precisa ser um JDK completo (com jlink), nao so um JRE
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\jlink.exe" goto jdk_ok

REM 3) procura um JDK 25 nos locais usuais
set "JAVA_HOME="
for %%B in ("%~dp0ferramentas\jdk" "%ProgramFiles%\Java\jdk-25" "%ProgramFiles%\Java\latest") do if not defined JAVA_HOME if exist "%%~B\bin\jlink.exe" set "JAVA_HOME=%%~B"
for /d %%D in ("%ProgramFiles%\Java\jdk-25*" "%ProgramFiles%\Eclipse Adoptium\jdk-25*" "%ProgramFiles%\Microsoft\jdk-25*" "%ProgramFiles%\Amazon Corretto\jdk25*" "%ProgramFiles%\Zulu\zulu-25*") do if not defined JAVA_HOME if exist "%%~D\bin\jlink.exe" set "JAVA_HOME=%%~D"
if not defined JAVA_HOME goto sem_jdk

:jdk_ok
set "PATH=%JAVA_HOME%\bin;%PATH%"
REM 4) confere a versao: o projeto exige o Java 25
set "JV="
for /f "tokens=3" %%V in ('java -version 2^>^&1 ^| findstr /i " version "') do if not defined JV set "JV=%%~V"
if not "%JV:~0,2%"=="25" goto versao_errada

REM 5) Go: so e necessario para gerar o DANFSe no navegador (WASM)
where go >nul 2>nul && goto go_ok
for %%G in ("%ProgramFiles%\Go\bin" "%~dp0ferramentas\go\bin") do if exist "%%~G\go.exe" set "PATH=%%~G;%PATH%"
where go >nul 2>nul || echo [aviso] Go nao encontrado: o DANFSe no navegador nao sera gerado. Rode preparar-ambiente.bat para instala-lo.
:go_ok
echo [ambiente] JDK em %JAVA_HOME% - Java %JV%
exit /b 0

:sem_jdk
echo.
echo ERRO: nao encontrei o JDK 25.
echo       Coloque o instalador em "ferramentas" e rode preparar-ambiente.bat como administrador,
echo       ou instale o JDK 25 e defina JAVA_HOME com a pasta do JDK, sem "\bin".
exit /b 1

:versao_errada
echo.
echo ERRO: o Java em "%JAVA_HOME%" e a versao "%JV%". O projeto exige o Java 25.
exit /b 1
