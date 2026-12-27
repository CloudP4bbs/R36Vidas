@echo off
rem 99Vidas no R36S - instalador para Windows. Duplo clique neste arquivo.
setlocal
title 99Vidas no R36S - Instalador
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Instalar-99Vidas-R36S.ps1"
if errorlevel 1 echo.
if errorlevel 1 echo O instalador terminou com erro. Leia a mensagem acima.
echo.
echo Pressione uma tecla para fechar...
pause >nul
endlocal
