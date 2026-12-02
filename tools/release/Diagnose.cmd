@echo off
rem ============================================================
rem  WaningOath - diagnostics. Writes diagnose.log next to this file.
rem  Run this when the game will not start or cannot connect.
rem  ASCII ONLY.
rem ============================================================
setlocal EnableExtensions
cd /d "%~dp0"
set "ROOT=%~dp0"
set "LOG=%ROOT%diagnose.log"

> "%LOG%" echo === WaningOath diagnose ===
>> "%LOG%" echo date: %DATE% %TIME%
>> "%LOG%" echo path: %ROOT%
>> "%LOG%" whoami:

whoami >> "%LOG%" 2>&1
>> "%LOG%" echo.
>> "%LOG%" echo === path check ===
powershell -NoProfile -Command "$p='%ROOT%'; $bad = ($p.ToCharArray() | Where-Object { [int]$_ -gt 127 }).Count; Write-Output ('non-ascii chars in path: ' + $bad)" >> "%LOG%" 2>&1
>> "%LOG%" echo.
>> "%LOG%" echo === write test ===
powershell -NoProfile -Command "try { $f=Join-Path '%ROOT%' 'write-test.tmp'; Set-Content -Path $f -Value 'ok' -ErrorAction Stop; Remove-Item $f -Force; Write-Output 'package dir: writable' } catch { Write-Output ('package dir: NOT writable -> ' + $_.Exception.Message) }" >> "%LOG%" 2>&1
>> "%LOG%" echo.
>> "%LOG%" echo === port 8720 ===
netstat -ano | findstr :8720 >> "%LOG%" 2>&1
>> "%LOG%" echo.
>> "%LOG%" echo === health ===
powershell -NoProfile -Command "try { $r = Invoke-WebRequest -UseBasicParsing -TimeoutSec 3 'http://127.0.0.1:8720/api/game/health'; Write-Output ('HTTP ' + $r.StatusCode); Write-Output $r.Content } catch { Write-Output ('health failed: ' + $_.Exception.Message) }" >> "%LOG%" 2>&1
>> "%LOG%" echo.
>> "%LOG%" echo === server process ===
tasklist /FI "IMAGENAME eq WaningOath.Server.exe" >> "%LOG%" 2>&1
>> "%LOG%" echo.
>> "%LOG%" echo === server.log (last 40 lines) ===
if exist "%ROOT%data\game\server.log" (
  powershell -NoProfile -Command "Get-Content '%ROOT%data\game\server.log' -Tail 40" >> "%LOG%" 2>&1
) else (
  >> "%LOG%" echo (no server.log)
)

echo.
echo [WaningOath] wrote %LOG%
echo Please send that file to the developer.
echo.
pause
endlocal
