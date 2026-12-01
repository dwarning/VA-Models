@echo off
rem Windows port of qa-tests.sh: runs the CMC QA tests in all model directories.
rem   Usage: qa-tests.bat [simulator]   (default: ngspice)
setlocal EnableExtensions

set "simulator=%~1"
if "%simulator%"=="" set "simulator=ngspice"

pushd "%~dp0"
for %%D in (bsim4\nmos bsim4\pmos bsim6\nmos bsim6\pmos bsimsoi\nmos bsimsoi\pmos hicum2\npn) do (
    echo.
    echo ====== %%D
    pushd "%%D"
    call run.bat %simulator%
    popd
)
popd

echo done
