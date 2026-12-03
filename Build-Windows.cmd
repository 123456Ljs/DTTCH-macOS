@echo off
setlocal
cd /d "%~dp0"
where python >nul 2>&1 || (echo Python is required & exit /b 1)
where cargo >nul 2>&1 || (echo Rust is required & exit /b 1)
where flutter >nul 2>&1 || (echo Flutter is required & exit /b 1)
if not defined VCPKG_ROOT (echo Set VCPKG_ROOT and prepare upstream dependencies first. & exit /b 1)
echo DEVELOPMENT PREVIEW ONLY - server authorization is not implemented.
python build.py --flutter --skip-portable-pack
exit /b %errorlevel%
