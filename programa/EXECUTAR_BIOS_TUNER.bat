@echo off
rem Uso: EXECUTAR_BIOS_TUNER.bat         abre o painel (pede Administrador)
rem      EXECUTAR_BIOS_TUNER.bat -Demo   simula uma BIOS e nao grava nada
if not exist "%~dp0painel.ps1" (
  echo Extraia o arquivo .zip inteiro para uma pasta e abra este arquivo de la.
  echo Extraiga todo el archivo .zip en una carpeta y abra este archivo desde alli.
  echo Extract the whole .zip file to a folder and open this file from there.
  pause
  exit /b 1
)
if /i "%~1"=="-Demo" goto ABRIR
fltmc >nul 2>&1
if not errorlevel 1 goto ABRIR
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b
:ABRIR
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0painel.ps1" %*
