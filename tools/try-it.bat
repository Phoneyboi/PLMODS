@echo off
rem Starts the PLMODS demo: a private PostgreSQL database with sample data, and the web app.
setlocal
cd /d "%~dp0"
if exist ".venv\ready.txt" goto start

set "PY="
for %%P in ("py -3" "python" "%USERPROFILE%\anaconda3\python.exe" "%USERPROFILE%\miniconda3\python.exe") do call :check %%P
if not defined PY goto nopython

echo Installing the packages into the .venv folder. This happens once and can take a few minutes.
%PY% -m venv .venv
if errorlevel 1 goto failed
".venv\Scripts\python.exe" -m pip install --disable-pip-version-check -r requirements-demo.txt
if errorlevel 1 goto failed
echo ready> ".venv\ready.txt"

:start
".venv\Scripts\python.exe" -m plmods_tools demo
if errorlevel 1 goto failed
goto end

:check
if defined PY exit /b 0
set "TRY=%~1"
if exist "%~1" set "TRY="%~1""
%TRY% -c "import sys; sys.exit(sys.version_info < (3, 11))" >nul 2>nul
if not errorlevel 1 set "PY=%TRY%"
exit /b 0

:nopython
echo Python 3.11 or later was not found. Install it from https://www.python.org/downloads/ and run this again.
goto end

:failed
echo.
echo The demo stopped because of the problem shown above.

:end
pause
