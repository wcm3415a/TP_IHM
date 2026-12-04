@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
TITLE Lanceur Global - Moteur de Fusion Multimodale

:: Se placer directement dans le dossier du script pour utiliser des chemins relatifs propres
cd /d "%~dp0"
set "ROOT_DIR=%CD%"

echo ========================================================
echo    DEMARRAGE DE L'ARCHITECTURE MULTIMODALE - IVY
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
    echo [ERREUR] Impossible de trouver ou d'installer Python 3.12.
    echo Installez Python 3.12 manuellement puis relancez projet.bat :
    echo   winget install Python.Python.3.12
    pause
    exit /b 1
)

echo [INFO] Utilisation de : !PYTHON_CMD!
!PYTHON_CMD! -m venv ".venv"
if errorlevel 1 (
    echo [ERREUR] Echec de la creation du .venv.
    pause
    exit /b 1
)

:CHECK_PYTHON_DEPS
".venv\Scripts\python.exe" -c "import mediapipe, ivy, cv2" >nul 2>&1
if not errorlevel 1 (
    echo [OK] Environnement Python et dependances prets.
    goto CHECK_EXES
)

echo [INFO] Installation des dependances Python (MediaPipe, OpenCV, Ivy)...
".venv\Scripts\python.exe" -m pip install --upgrade pip >nul 2>&1
if exist "requirement.txt" (
    ".venv\Scripts\python.exe" -m pip install -r "requirement.txt"
) else if exist "requirements.txt" (
    ".venv\Scripts\python.exe" -m pip install -r "requirements.txt"
) else (
    ".venv\Scripts\python.exe" -m pip install mediapipe==0.10.21 ivy-python
)

".venv\Scripts\python.exe" -c "import mediapipe, ivy, cv2" >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] L'installation des dependances Python a echoue.
    pause
    exit /b 1
)
echo [OK] Dependances Python installees avec succes.
echo.

:: ========================================================
:: 2. VERIFICATION / GENERATION DES EXECUTABLES PROCESSING
:: ========================================================
:CHECK_EXES
set "NEED_BUILD=0"
if not exist "OneDollarIvy-main\OneDollarIvy-main\windows-amd64\*.exe" set "NEED_BUILD=1"
if not exist "Palette\Palette\windows-amd64\Palette.exe" set "NEED_BUILD=1"
if not exist "fusion\windows-amd64\fusion.exe" set "NEED_BUILD=1"

if "!NEED_BUILD!"=="0" (
    echo [OK] Tous les executables Processing sont deja presents.
    goto LAUNCH_ALL
)

echo [INFO] Executables manquants detectes. Recherche de Processing 4...
call :FIND_PROCESSING

if not defined PROCESSING_JAVA (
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
        echo Verifiez votre connexion Internet ou placez le dossier Processing dans %ROOT_DIR%.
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

if not defined PROCESSING_JAVA (
    echo [ERREUR] Impossible de trouver processing-java.exe apres installation.
    pause
    exit /b 1
)

echo [OK] Processing trouve : !PROCESSING_JAVA!
echo.

:: Build OneDollarIvy (copie temporaire car le dossier s'appelle OneDollarIvy-main mais le sketch principal est OneDollarIvy.pde)
if not exist "OneDollarIvy-main\OneDollarIvy-main\windows-amd64\*.exe" (
    echo [BUILD 1/3] Generation de l'executable OneDollarIvy...
    set "TMP_ONEDOLLAR=%TEMP%\OneDollarIvy_build\OneDollarIvy"
    if exist "%TEMP%\OneDollarIvy_build" rmdir /s /q "%TEMP%\OneDollarIvy_build"
    mkdir "!TMP_ONEDOLLAR!"
    xcopy /E /I /Y /Q "%ROOT_DIR%\OneDollarIvy-main\OneDollarIvy-main\*" "!TMP_ONEDOLLAR!\" >nul
    if exist "!TMP_ONEDOLLAR!\windows-amd64" rmdir /s /q "!TMP_ONEDOLLAR!\windows-amd64"
    "!PROCESSING_JAVA!" --sketch="!TMP_ONEDOLLAR!" --output="%ROOT_DIR%\OneDollarIvy-main\OneDollarIvy-main\windows-amd64" --force --export
    set "BUILD_ERR=!errorlevel!"
    if exist "%TEMP%\OneDollarIvy_build" rmdir /s /q "%TEMP%\OneDollarIvy_build"
    if not "!BUILD_ERR!"=="0" (
        echo [ERREUR] Echec de la compilation de OneDollarIvy.
        pause
        exit /b 1
    )
)

:: Build Palette
if not exist "Palette\Palette\windows-amd64\Palette.exe" (
    echo [BUILD 2/3] Generation de l'executable Palette...
    "!PROCESSING_JAVA!" --sketch="%ROOT_DIR%\Palette\Palette" --output="%ROOT_DIR%\Palette\Palette\windows-amd64" --force --export
    if errorlevel 1 (
        echo [ERREUR] Echec de la compilation de Palette.
        pause
        exit /b 1
    )
)

:: Build Fusion
if not exist "fusion\windows-amd64\fusion.exe" (
    echo [BUILD 3/3] Generation de l'executable Fusion...
    "!PROCESSING_JAVA!" --sketch="%ROOT_DIR%\fusion" --output="%ROOT_DIR%\fusion\windows-amd64" --force --export
    if errorlevel 1 (
        echo [ERREUR] Echec de la compilation de Fusion.
        pause
        exit /b 1
    )
)

echo [OK] Tous les executables Processing ont ete generes.
echo.

:: ========================================================
:: 3. LANCEMENT DE TOUS LES MODULES
:: ========================================================
:LAUNCH_ALL
if /i "%~1"=="--setup-only" (
    echo [OK] Mode --setup-only : installation et generation terminees.
    exit /b 0
)

echo ========================================================
echo    LANCEMENT DES 5 MODULES...
echo ========================================================

:: 1. Reconnaissance vocale SRA5
echo [1/5] Demarrage de SRA5...
start "SRA5" /D "%ROOT_DIR%\sra5\sra5" "sra5.exe" -b 127.255.255.255:2010 -g grammar.grxml -p on
timeout /t 1 /nobreak >nul

:: 2. Script Camera MediaPipe
echo [2/5] Demarrage de la camera MediaPipe...
start "CameraGesture" /D "%ROOT_DIR%" "%ROOT_DIR%\.venv\Scripts\python.exe" "%ROOT_DIR%\camera_gesture.py"
timeout /t 1 /nobreak >nul

:: 3. OneDollarIvy
echo [3/5] Demarrage de OneDollarIvy...
set "ONEDOLLAR_EXE="
for %%F in ("%ROOT_DIR%\OneDollarIvy-main\OneDollarIvy-main\windows-amd64\*.exe") do set "ONEDOLLAR_EXE=%%~nxF"
if defined ONEDOLLAR_EXE (
    start "OneDollarIvy" /D "%ROOT_DIR%\OneDollarIvy-main\OneDollarIvy-main\windows-amd64" "!ONEDOLLAR_EXE!"
) else (
    echo [ERREUR] Executable OneDollarIvy introuvable.
)
timeout /t 1 /nobreak >nul

:: 4. Palette
echo [4/5] Demarrage de la Palette...
start "Palette" /D "%ROOT_DIR%\Palette\Palette\windows-amd64" "Palette.exe"
timeout /t 1 /nobreak >nul

:: 5. Fusion
echo [5/5] Demarrage du Dashboard Fusion...
start "Fusion" /D "%ROOT_DIR%\fusion\windows-amd64" "fusion.exe"

echo.
echo ========================================================
echo    TOUS LES EXECUTABLES SONT LANCES
echo ========================================================
pause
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
set "PROCESSING_JAVA="
:: 1. Dossier local du projet (ex: processing-4.3 ou Processing)
for /d %%D in ("%ROOT_DIR%\processing*") do (
    if exist "%%~fD\processing-java.exe" (
        set "PROCESSING_JAVA=%%~fD\processing-java.exe"
        exit /b 0
    )
)
:: 2. Dans le PATH
for /f "delims=" %%P in ('where processing-java.exe 2^>nul') do (
    set "PROCESSING_JAVA=%%P"
    exit /b 0
)
:: 3. Emplacements courants Windows
for /d %%D in ("C:\Program Files\processing*" "%LOCALAPPDATA%\Programs\processing*" "%USERPROFILE%\Downloads\processing*" "%USERPROFILE%\Documents\processing*") do (
    if exist "%%~fD\processing-java.exe" (
        set "PROCESSING_JAVA=%%~fD\processing-java.exe"
        exit /b 0
    )
)
exit /b 0
