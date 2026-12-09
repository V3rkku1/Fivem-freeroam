@echo off
setlocal
rem Freeroam updater. Put this file in your server-data folder (next to "resources") and double-click it.
rem First run: clones the repo into fr-src and links fr-src\resources as resources\[fr] (old folder kept as fr-backup-NNNN).
rem Later runs: git pull. "update.bat /auto" skips the pauses, for Task Scheduler.
cd /d "%~dp0"
set "REPO=https://github.com/V3rkku1/Fivem-freeroam"
set "BRANCH=claude/fivem-server-base-hldd7z"
set "LAYOUT=[garage]\fr_garage\data\layouts.json"
set "P=pause"
if /i "%~1"=="/auto" set "P=rem"

where git >nul 2>nul || (echo Git is not installed. Get it from https://git-scm.com/download/win & %P% & exit /b 1)
if not exist "resources\" (echo Put update.bat in your server-data folder, next to the resources folder. & %P% & exit /b 1)

if exist "fr-src\.git" goto pull

echo Downloading freeroam into fr-src ...
git clone -b %BRANCH% %REPO% fr-src || (%P% & exit /b 1)
if exist "resources\[fr]\%LAYOUT%" copy /y "resources\[fr]\%LAYOUT%" "fr-src\resources\%LAYOUT%" >nul
if exist "resources\[fr]" move "resources\[fr]" "fr-backup-%RANDOM%" >nul
goto link

:pull
echo Updating fr-src ...
git -C fr-src pull --ff-only || (echo Update failed. Files inside fr-src were probably edited: undo them with "git -C fr-src checkout -- ." & %P% & exit /b 1)

:link
if not exist "resources\[fr]" mklink /J "resources\[fr]" "fr-src\resources" >nul || (echo Could not link resources\[fr]. & %P% & exit /b 1)

echo Done. Restart the server in txAdmin to load the update.
%P%
