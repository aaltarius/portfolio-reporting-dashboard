@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

echo.
echo  ============================================================
echo   Portfolio Dashboard - Creazione versione pulita
echo  ============================================================
echo.
echo  Crea una COPIA del progetto nella cartella accanto, con i soli
echo  file elencati qui sotto (elenco positivo): codice, requisiti e
echo  documentazione di base. Tutto il resto NON viene copiato, anche
echo  se in futuro compaiono nuove cartelle di dati.
echo  L'originale NON viene toccato.
echo.

:: Cartella sorgente = cartella di questo script
set "SRC=%~dp0"
set "SRC=%SRC:~0,-1%"

:: Cartella destinazione = sibling
for %%A in ("%SRC%\..") do set "PARENT=%%~fA"
set "DEST=%PARENT%\portfolio_pulito"

echo  Sorgente    : %SRC%
echo  Destinazione: %DEST%
echo.
set /p CONFIRM= Procedere? [S/N]:
if /i "!CONFIRM!" neq "S" (
    echo.
    echo  Annullato.
    pause
    exit /b 0
)

echo.
echo  [1/4] Pulizia destinazione precedente...
if exist "%DEST%" (
    rmdir /s /q "%DEST%"
    if exist "%DEST%" (
        echo  ERRORE: impossibile eliminare %DEST%
        echo  Chiudi eventuali file aperti dalla cartella e riprova.
        pause
        exit /b 1
    )
)
mkdir "%DEST%"

echo  [2/4] Copia dei soli file ammessi...
:: ELENCO POSITIVO. Per distribuire un file nuovo va aggiunto qui.
:: Mai aggiungere data, backups, tests, .git, .superpowers, .claude, CLAUDE.md.
set "ROOT_FILES=app.py requirements.txt requirements-dev.txt pytest.ini avvia_portafoglio.bat configura_sincronizzazione_mobile.bat crea_versione_pulita.bat aggiorna_remoto.php .gitignore .gitattributes LICENSE README.md CONTRIBUTING.md CHANGELOG.md"
robocopy "%SRC%" "%DEST%" %ROOT_FILES% /NFL /NDL /NJH /NJS /nc /ns /np >nul
if errorlevel 8 goto :copy_error

for %%D in (core ui persistence tools static .streamlit) do (
    if exist "%SRC%\%%D" (
        robocopy "%SRC%\%%D" "%DEST%\%%D" /E /NFL /NDL /NJH /NJS /nc /ns /np ^
          /XD __pycache__ ^
          /XF *.pyc *.pyo *.pyd secrets.toml *.sqlite3 *.sqlite3-wal *.sqlite3-shm *.parquet *.gz *.log *.lock *.bak *.pickle *.pkl >nul
        if errorlevel 8 goto :copy_error
    )
)

:: Documentazione di base (non il diario, l'archivio, la sincronizzazione, i riferimenti)
robocopy "%SRC%\docs" "%DEST%\docs" README.md STATO.md BACKLOG.md /NFL /NDL /NJH /NJS /nc /ns /np >nul
if errorlevel 8 goto :copy_error
for %%D in (architettura adr sviluppo guide) do (
    if exist "%SRC%\docs\%%D" (
        robocopy "%SRC%\docs\%%D" "%DEST%\docs\%%D" /E /NFL /NDL /NJH /NJS /nc /ns /np >nul
        if errorlevel 8 goto :copy_error
    )
)

echo  [3/4] Creazione struttura cartelle dati vuote...
mkdir "%DEST%\data\portfolio"          2>nul
mkdir "%DEST%\data\prices"             2>nul
mkdir "%DEST%\data\logs"               2>nul
mkdir "%DEST%\data\ai_reports"         2>nul
mkdir "%DEST%\data\config"             2>nul
mkdir "%DEST%\data\indices"            2>nul
mkdir "%DEST%\data\cache\analytics"    2>nul
mkdir "%DEST%\data\cache\figures"      2>nul
mkdir "%DEST%\data\cache\derived_runtime" 2>nul
mkdir "%DEST%\backups"                 2>nul

echo  [4/4] Verifica: nella copia non deve esserci alcun dato...
set "WARN=0"
:: Nessun file dentro data e backups (le cartelle devono restare vuote)
for %%D in (data backups) do (
    for /f "delims=" %%F in ('dir /a-d /s /b "%DEST%\%%D" 2^>nul') do (
        set "WARN=1" & echo  ATTENZIONE - file in %%D: %%F
    )
)
:: Cartelle che non devono mai esistere nella copia
for %%D in (.git .claude .superpowers tests _archivio_temporaneo data\segreti) do (
    if exist "%DEST%\%%D" set "WARN=1" & echo  ATTENZIONE - cartella %%D presente
)
:: Tipi di file che sono sempre dati o segreti, ovunque siano finiti
for /f "delims=" %%F in ('dir /a-d /s /b "%DEST%\*.sqlite3" "%DEST%\*.sqlite3-wal" "%DEST%\*.parquet" "%DEST%\*.gz" "%DEST%\*.pickle" "%DEST%\*.pkl" "%DEST%\*.log" "%DEST%\*.bak" "%DEST%\rapporto_*.json" "%DEST%\secrets.toml" "%DEST%\ai_config.json" "%DEST%\cloudflare.json" 2^>nul') do (
    set "WARN=1" & echo  ATTENZIONE - file riservato: %%F
)
if exist "%DEST%\CLAUDE.md" set "WARN=1" & echo  ATTENZIONE - CLAUDE.md presente

echo.
if "!WARN!" == "1" (
    echo  *** COPIA NON VALIDA: contiene file riservati. NON consegnarla. ***
    rmdir /s /q "%DEST%" 2>nul
    echo  La copia e' stata eliminata. Correggi l'elenco e riprova.
    pause
    exit /b 2
) else (
    echo  ============================================================
    echo   Tutto OK. Versione pulita creata in:
    echo   %DEST%
    echo  ============================================================
    echo.
    echo  Chi la riceve dovra':
    echo   1. Installare Python 3.11+
    echo   2. pip install -r requirements.txt
    echo   3. Avviare con avvia_portafoglio.bat oppure:
    echo      streamlit run app.py
    echo.
    echo  Al primo avvio l'app si inizializza con un portafoglio vuoto.
)
echo.
pause
exit /b 0

:copy_error
echo  ERRORE durante la copia (codice %errorlevel%).
pause
exit /b 1
