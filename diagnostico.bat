@echo off
REM Gera um relatorio de suporte na Area de Trabalho (diagnostico-calculadora-rtc.txt). Pode levar ate 2 minutos.
REM Envie o arquivo gerado a quem mantem o programa.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0diagnostico.ps1"
echo.
pause
