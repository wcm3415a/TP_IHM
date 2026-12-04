@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
TITLE Studio Multimodal - Lanceur (Put-That-There / Ivy)

:: Se placer directement dans le dossier du script
cd /d "%~dp0"
set "ROOT_DIR=%CD%"

echo ========================================================
echo    STUDIO MULTIMODAL - PUT-THAT-THERE (BUS IVY)
echo    Createurs : Louis, Imran et Ferreol
echo ========================================================
echo.

:: ========================================================
:: 1. ENVIRONNEMENT PYTHON 3.12 ET DEPENDANCES
:: ========================================================
if exist ".venv\Scripts\python.exe" goto CHECK_PYTHON_DEPS

echo [INFO] Creation de l'environnement virtuel Python (.venv)...
call :FIND_PYTHON
if not defined PYTHON_CMD (
    echo [INFO] Python 3.12 introuvable. Tentative d'installation via winget...
    winget install -e --id Python.Python.3.12 --accept-package-agreements --accept-source-agreements
    call :FIND_PYTHON
)

if not defined PYTHON_CMD (
    echo [AVERTISSEMENT] Python 3.12 introuvable. La camera MediaPipe sera desactivee.
    goto CHECK_EXES
)

echo [INFO] Utilisation de : !PYTHON_CMD!
!PYTHON_CMD! -m venv ".venv"
if errorlevel 1 (
    echo [AVERTISSEMENT] Echec de la creation du .venv. Poursuite sans camera.
    goto CHECK_EXES
)

:CHECK_PYTHON_DEPS
".venv\Scripts\python.exe" -c "import mediapipe, ivy, cv2" >nul 2>&1
if not errorlevel 1 (
    echo [OK] Environnement Python et dependances camera prets.
    goto CHECK_EXES
)

echo [INFO] Installation des dependances Python (MediaPipe, OpenCV, Ivy)...
".venv\Scripts\python.exe" -m pip install --upgrade pip >nul 2>&1
if exist "requirement.txt" (
    ".venv\Scripts\python.exe" -m pip install -r "requirement.txt"
) else (
    ".venv\Scripts\python.exe" -m pip install mediapipe==0.10.21 ivy-python
)

:: ========================================================
:: 2. VERIFICATION / GENERATION DE L'APPLICATION UNIFIEE
:: ========================================================
:CHECK_EXES
if /i "%~1"=="--legacy" goto LAUNCH_LEGACY

set "NEED_BUILD=0"
if /i "%~1"=="--rebuild" set "NEED_BUILD=1"
if not exist "StudioMultimodal\windows-amd64\StudioMultimodal.exe" (
    if not exist "StudioMultimodal\windows-amd64\lib\StudioMultimodal.jar" set "NEED_BUILD=1"
)

if "!NEED_BUILD!"=="0" (
    echo [OK] Application unifiee StudioMultimodal prete.
    goto LAUNCH_STUDIO
)

echo [INFO] Compilation de StudioMultimodal... Recherche de Processing 4...
call :FIND_PROCESSING

if not defined PROCESSING_DIR (
    echo [INFO] Processing 4 introuvable. Telechargement automatique de Processing 4.3 portable...
    set "PROC_URL=https://github.com/processing/processing4/releases/download/processing-1293-4.3/processing-4.3-windows-x64.zip"
    set "PROC_ZIP=%ROOT_DIR%\processing-4.3-windows-x64.zip"

    where curl.exe >nul 2>&1
    if not errorlevel 1 (
        curl.exe -L --fail --progress-bar -o "!PROC_ZIP!" "!PROC_URL!"
    ) else (
        powershell -NoProfile -Command "Invoke-WebRequest -Uri '!PROC_URL!' -OutFile '!PROC_ZIP!'"
    )

    if not exist "!PROC_ZIP!" (
        echo [ERREUR] Echec du telechargement de Processing 4.3.
        pause
        exit /b 1
    )

    echo [INFO] Extraction de Processing 4.3...
    where tar.exe >nul 2>&1
    if not errorlevel 1 (
        tar.exe -xf "!PROC_ZIP!" -C "%ROOT_DIR%"
    ) else (
        powershell -NoProfile -Command "Expand-Archive -Path '!PROC_ZIP!' -DestinationPath '%ROOT_DIR%' -Force"
    )
    del /f /q "!PROC_ZIP!" >nul 2>&1
    call :FIND_PROCESSING
)

if not defined PROCESSING_DIR (
    echo [ERREUR] Impossible de trouver Processing 4 apres installation.
    pause
    exit /b 1
)

echo [INFO] Compilation de StudioMultimodal avec Processing...
"!PROCESSING_DIR!\java\bin\java.exe" -cp "!PROCESSING_DIR!\lib\*;!PROCESSING_DIR!\core\library\*;!PROCESSING_DIR!\modes\java\mode\*" processing.mode.java.Commander --sketch="%ROOT_DIR%\StudioMultimodal" --output="%ROOT_DIR%\StudioMultimodal\windows-amd64" --force --export
if not exist "%ROOT_DIR%\StudioMultimodal\windows-amd64\StudioMultimodal.exe" (
    if not exist "%ROOT_DIR%\StudioMultimodal\windows-amd64\lib\StudioMultimodal.jar" (
        echo [ERREUR] Echec de la compilation de StudioMultimodal.
        pause
        exit /b 1
    )
)

echo [OK] StudioMultimodal genere avec succes.

:LAUNCH_STUDIO
if /i "%~1"=="--setup-only" (
    echo [OK] Mode --setup-only : installation et generation terminees.
    exit /b 0
)

echo [LANCEMENT] Ouverture de StudioMultimodal en plein ecran...
if exist "%ROOT_DIR%\StudioMultimodal\windows-amd64\StudioMultimodal.exe" (
    start "" /D "%ROOT_DIR%\StudioMultimodal\windows-amd64" "%ROOT_DIR%\StudioMultimodal\windows-amd64\StudioMultimodal.exe"
) else (
    set "JAVAW_EXE=%ROOT_DIR%\StudioMultimodal\windows-amd64\java\bin\javaw.exe"
    if not exist "!JAVAW_EXE!" set "JAVAW_EXE=%ROOT_DIR%\processing-4.3\java\bin\javaw.exe"
    start "" /D "%ROOT_DIR%\StudioMultimodal\windows-amd64" "!JAVAW_EXE!" -Djna.nosys=true -Djava.library.path=lib -cp "lib\*" StudioMultimodal
)
exit /b 0

:: ========================================================
:: MODE LEGACY (5 FENETRES SEPAREES) SI APPELE AVEC --legacy
:: ========================================================
:LAUNCH_LEGACY
echo [INFO] Lancement en mode multi-fenetres (legacy)...
start "SRA5" /D "%ROOT_DIR%\sra5\sra5" "sra5.exe" -b 127.255.255.255:2010 -g grammar.grxml -p on
timeout /t 1 /nobreak >nul
start "CameraGesture" /D "%ROOT_DIR%" "%ROOT_DIR%\.venv\Scripts\python.exe" "%ROOT_DIR%\camera_gesture.py"
timeout /t 1 /nobreak >nul
for %%F in ("%ROOT_DIR%\OneDollarIvy-main\OneDollarIvy-main\windows-amd64\*.exe") do (
    start "OneDollarIvy" /D "%ROOT_DIR%\OneDollarIvy-main\OneDollarIvy-main\windows-amd64" "%%~nxF"
)
timeout /t 1 /nobreak >nul
start "Palette" /D "%ROOT_DIR%\Palette\Palette\windows-amd64" "Palette.exe"
timeout /t 1 /nobreak >nul
start "Fusion" /D "%ROOT_DIR%\fusion\windows-amd64" "fusion.exe"
exit /b 0

:: ========================================================
:: FONCTIONS UTILITAIRES
:: ========================================================
:FIND_PYTHON
set "PYTHON_CMD="
py -3.12 --version >nul 2>&1
if not errorlevel 1 (
    set "PYTHON_CMD=py -3.12"
    exit /b 0
)
if exist "C:\Program Files\Python312\python.exe" (
    set PYTHON_CMD="C:\Program Files\Python312\python.exe"
    exit /b 0
)
if exist "%LOCALAPPDATA%\Programs\Python\Python312\python.exe" (
    set PYTHON_CMD="%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
    exit /b 0
)
for /f "tokens=2 delims= " %%V in ('python --version 2^>^&1') do (
    echo %%V | findstr /b "3.12." >nul 2>&1
    if not errorlevel 1 (
        set "PYTHON_CMD=python"
        exit /b 0
    )
)
exit /b 0

:FIND_PROCESSING
set "PROCESSING_DIR="
for /d %%D in ("%ROOT_DIR%\processing*") do (
    if exist "%%~fD\java\bin\java.exe" (
        set "PROCESSING_DIR=%%~fD"
        exit /b 0
    )
)
for /d %%D in ("C:\Program Files\processing*" "%LOCALAPPDATA%\Programs\processing*" "%USERPROFILE%\Downloads\processing*" "%USERPROFILE%\Documents\processing*") do (
    if exist "%%~fD\java\bin\java.exe" (
        set "PROCESSING_DIR=%%~fD"
        exit /b 0
    )
)
exit /b 0
