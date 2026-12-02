@echo off
rem ============================================================
rem  WaningOath - launcher
rem
rem  1) point APPDATA at the package (portable; no user-profile
rem     permission problems, no admin needed)
rem  2) kill a stale service (a leftover instance holds :8720 and
rem     the new one exits silently -- that looks exactly like
rem     "the client cannot connect")
rem  3) start the service, then poll /api/game/health AND check that
rem     the answering service is THIS folder's data root (another
rem     copy of the game may be running elsewhere)
rem  4) only then start the client
rem
rem  ASCII ONLY: cmd.exe reads this file in the OEM code page.
rem ============================================================
setlocal EnableExtensions
cd /d "%~dp0"

set "ROOT=%~dp0"
set "APPDATA=%ROOT%data\appdata"
set "LOCALAPPDATA=%ROOT%data\appdata"
if not exist "%APPDATA%" mkdir "%APPDATA%" >nul 2>&1
if not exist "%ROOT%data\game" mkdir "%ROOT%data\game" >nul 2>&1

echo [WaningOath] stopping any stale game service ...
tasklist /FI "IMAGENAME eq WaningOath.Server.exe" 2>nul | findstr /I "WaningOath.Server.exe" >nul
if not errorlevel 1 (
  taskkill /IM WaningOath.Server.exe /F >nul 2>&1
  if errorlevel 1 (
    echo   note: could not stop WaningOath.Server.exe - it is probably running
    echo         as administrator. Close it from Task Manager, then retry.
  )
)

echo [WaningOath] starting game service on :8720 ...
start "WaningOath Service" /min cmd /c ""%ROOT%server\WaningOath.Server.exe" --port 8720 --store "%ROOT%data\game\players" --audit "%ROOT%data\game\audit.jsonl" >> "%ROOT%data\game\server.log" 2>&1"

echo [WaningOath] waiting for the service ...
set /a tries=0
:wait
set /a tries+=1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$want='%ROOT%data'; try { $r = Invoke-RestMethod -UseBasicParsing -TimeoutSec 2 'http://127.0.0.1:8720/api/game/health' } catch { exit 1 }; if ($r.dataRoot -and ($r.dataRoot.TrimEnd('\') -ieq $want.TrimEnd('\'))) { exit 0 } else { exit 2 }"
set "RC=%errorlevel%"
if "%RC%"=="0" goto ready
if "%RC%"=="2" goto other
if %tries% GEQ 20 goto failed
timeout /t 1 /nobreak >nul
goto wait

:ready
echo [WaningOath] service is up. starting client ...
start "" "%ROOT%client\WaningOath.exe"
goto :done

:other
echo.
echo [WaningOath] Another copy of the game service is already running
echo             (its data folder is not this one).
echo   Close that one first: Task Manager ^> WaningOath.Server.exe ^> End task.
echo   Then run StartGame.cmd again.
echo.
echo   Details: run Diagnose.cmd
pause
goto :done

:failed
echo.
echo [WaningOath] FAILED: no answer on 127.0.0.1:8720.
echo   1. server log : %ROOT%data\game\server.log
echo   2. port owner : netstat -ano ^| findstr :8720
echo   3. run Diagnose.cmd and send diagnose.log
echo.
pause

:done
endlocal
