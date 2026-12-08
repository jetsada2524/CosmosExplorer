@echo off
REM ==============================================================
REM  start_game.bat - run the game in kiosk mode, restart if it crashes
REM  Put this file in the same folder as CosmosExplorer.exe
REM  - Staff presses "Close program" in the Admin page -> exit code 0 -> stop
REM  - Game crashed / was killed (any other code) -> wait 3 s and relaunch
REM ==============================================================
setlocal
cd /d "%~dp0"
set GAME_EXE=CosmosExplorer.exe

:loop
start "" /wait "%GAME_EXE%"
set CODE=%ERRORLEVEL%
if "%CODE%"=="0" goto end
echo [%date% %time%] game exited with code %CODE% - restarting>> kiosk_log.txt
timeout /t 3 /nobreak > nul
goto loop

:end
echo [%date% %time%] closed by staff>> kiosk_log.txt
endlocal
