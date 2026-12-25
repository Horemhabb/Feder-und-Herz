@echo off
rem Alles, was du im Spielordner lokal geändert hast, mit einem Befehl auf GitHub bringen (Windows).
rem Aufruf aus dem Repo-Ordner:   herz-und-feder-3d\tools\sync.bat "kurze Beschreibung"
rem Es wird nie etwas überschrieben: Was auf GitHub liegt, wird zuerst dazugeholt. Passt es nicht zusammen, bleibt
rem hier alles, wie es war, und nichts wird hochgeladen.
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
rem Die Doppelpunkte sind kein Schmuck: Windows liest dieses Skript während des Laufs weiter. Holt die alte Fassung
rem diese hier von GitHub, macht sie irgendwo in dem Feld weiter, und dort darf nichts Falsches stehen.

rem Aus demselben Grund läuft ab hier eine Kopie: Git darf sync.bat austauschen, ohne den Lauf zu stören.
if "%~1"=="--kopie" goto start
copy /y "%~f0" "%TEMP%\herz_und_feder_sync.bat" >nul
if errorlevel 1 goto kopie
"%TEMP%\herz_und_feder_sync.bat" --kopie "%~dp0..\.." "%~1"

:start
setlocal
cd /d "%~2"
if errorlevel 1 goto ordner
set "BESCHREIBUNG=%~3"
if "%BESCHREIBUNG%"=="" set "BESCHREIBUNG=Stand vom PC"

rem Hängt noch ein abgebrochener Lauf? Zurück auf den Stand davor (nichts Festgeschriebenes geht verloren).
git rebase --abort >nul 2>nul
git merge --abort >nul 2>nul

git fetch -q origin
if errorlevel 1 goto netz
git checkout -q mac-pc 2>nul || git checkout -q -b mac-pc
if errorlevel 1 goto zweig

rem Nur der Spielordner. Was sonst im Repo-Ordner herumliegt, bleibt auf diesem PC.
git add -A -- herz-und-feder-3d
rem Godots eigene .import-Dateien nicht mitnehmen (werden beim Bauen neu erzeugt)
git reset -q -- ":(glob)**/*.import"
git diff --cached --quiet
if not errorlevel 1 goto holen
git commit -q -m "%BESCHREIBUNG%"
if errorlevel 1 goto schreiben

:holen
rem Zuerst, was schon auf mac-pc liegt (ein anderer Rechner, Claude), dann der Stand von main.
git rev-parse -q --verify origin/mac-pc >nul 2>nul
if errorlevel 1 goto haupt
git merge -q --no-edit --autostash origin/mac-pc
if errorlevel 1 goto konflikt
:haupt
git merge -q --no-edit --autostash origin/main
if errorlevel 1 goto konflikt

git push -q -u origin mac-pc
if errorlevel 1 goto hochladen
echo Fertig. Dein Stand liegt auf GitHub im Zweig mac-pc.
exit /b 0

:konflikt
git merge --abort >nul 2>nul
echo NICHT hochgeladen: Dein Stand und der auf GitHub passen nicht zusammen.
echo Hier ist nichts verloren. Bitte Claude Bescheid sagen: "sync.bat meldet einen Konflikt".
exit /b 1
:netz
echo NICHT hochgeladen: GitHub ist nicht erreichbar. Internet prüfen und noch einmal starten.
exit /b 1
:zweig
echo NICHT hochgeladen: Der Zweig mac-pc liess sich nicht öffnen. Bitte Claude Bescheid sagen.
git status --short
exit /b 1
:schreiben
echo NICHT hochgeladen: Das Festschreiben ist gescheitert. Bitte die Zeilen darüber an Claude schicken.
exit /b 1
:hochladen
echo NICHT hochgeladen: GitHub hat abgelehnt. Bitte die Zeilen darüber an Claude schicken.
exit /b 1
:ordner
:kopie
echo NICHT hochgeladen: Das Skript konnte nicht starten. Bitte die Zeilen darüber an Claude schicken.
exit /b 1
