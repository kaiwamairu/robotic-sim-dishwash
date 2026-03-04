@echo off
setlocal EnableExtensions EnableDelayedExpansion

REM =============================================================================
REM  robotic-sim-dishwash : Conda setup (Python 3.11 + deps + CUDA 12.1 torch)
REM
REM  Run this from the repo root (same folder as requirements.runpod.txt)
REM
REM  Usage:
REM    setup_robotic_sim_conda_cuda121.bat
REM    setup_robotic_sim_conda_cuda121.bat dishwash
REM
REM  Args:
REM    %1 = conda env name (default: dishwash)
REM =============================================================================

set ENV_NAME=%~1
if "%ENV_NAME%"=="" set ENV_NAME=dishwash

set REQ_FILE=requirements.runpod.txt
if not exist "%REQ_FILE%" (
  echo [ERROR] %REQ_FILE% not found. Please run this from the repo root.
  exit /b 1
)

where conda >NUL 2>NUL
if not %ERRORLEVEL%==0 (
  echo [ERROR] conda not found on PATH.
  echo         Open "Anaconda Prompt" ^(or a terminal where conda is initialized^) and re-run.
  exit /b 1
)

echo [INFO] Using conda env: %ENV_NAME%

REM ---- create env if missing ----
conda env list | findstr /I /C:"%ENV_NAME%" >NUL 2>NUL
if %ERRORLEVEL%==0 (
  echo [OK] conda env exists: %ENV_NAME%
) else (
  echo [INFO] Creating conda env %ENV_NAME% with Python 3.11 ...
  conda create -n %ENV_NAME% python=3.11 -y
  if not %ERRORLEVEL%==0 (
    echo [ERROR] Failed to create conda env.
    exit /b 1
  )
)

REM ---- activate ----
REM NOTE: This works when conda is initialized (e.g., Anaconda Prompt)
call conda activate %ENV_NAME%
if not %ERRORLEVEL%==0 (
  echo [ERROR] Failed to activate env. Try running this inside "Anaconda Prompt".
  exit /b 1
)

echo [INFO] Upgrading pip...
python -m pip install -U pip wheel setuptools
if not %ERRORLEVEL%==0 (
  echo [ERROR] pip upgrade failed.
  exit /b 1
)

echo [INFO] Installing PyTorch (CUDA 12.1 / cu121)...
python -m pip install --index-url https://download.pytorch.org/whl/cu121 torch torchvision torchaudio
if not %ERRORLEVEL%==0 (
  echo [ERROR] Torch install failed.
  echo         If you don't need GPU, you can skip this step and install CPU torch instead.
  exit /b 1
)

echo [INFO] Installing project requirements: %REQ_FILE%
python -m pip install -r "%REQ_FILE%"
if not %ERRORLEVEL%==0 (
  echo [ERROR] requirements install failed.
  exit /b 1
)

echo [INFO] Installing extra utilities (python-dotenv, tqdm)...
python -m pip install -U python-dotenv tqdm

REM ---- optional .env.local ----
if not exist ".env.local" (
  if exist ".env.example" (
    echo [INFO] Creating .env.local from .env.example ...
    copy ".env.example" ".env.local" >NUL
  )
)

REM ---- smoke test ----
if exist "scripts\runpod_verify.py" (
  echo [INFO] Running smoke test: scripts\runpod_verify.py
  python scripts\runpod_verify.py
  if not %ERRORLEVEL%==0 (
    echo [WARN] Smoke test returned error. Check messages above.
  )
) else (
  echo [WARN] scripts\runpod_verify.py not found; skipping smoke test.
)

echo.
echo [DONE] Conda environment ready.
echo   Activate later with:  conda activate %ENV_NAME%
echo.
endlocal
