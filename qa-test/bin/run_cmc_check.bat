@echo off
rem
rem   Windows port of run_cmc_check
rem
rem   Runs the CMC QA tests of a model and compares the simulated
rem   results against the reference results. runQaTests.pl does the
rem   work and expects a perl module SIMULATOR.pm for each simulator.
rem
rem   Usage: run_cmc_check.bat [options] target [target ...]
rem     options:  --executable NAME   simulator command (e.g. ngspice_con)
rem               --srcdir DIR        source directory passed to runQaTests.pl
rem               --results DIR       results directory (default: results)
rem               -qa FILE            QA spec file (default: qaSpec)
rem     targets:  all ngspice hspice ads clean clean_ngspice clean_hspice clean_ads
rem
rem   Environment:
rem     QA_EXECUTABLE     same as --executable
rem     testProgramFlags  overrides default flags (-nw), e.g. "-d -V" keeps netlists
rem
rem   ngspice.exe on Windows is the GUI version and cannot read a netlist from
rem   stdin, so for ngspice the console version ngspice_con is used unless an
rem   executable is given explicitly.
rem

setlocal EnableExtensions EnableDelayedExpansion

set "qaSpecFile=qaSpec"
set "qaResultsDirectory=results"

rem runQaTests.pl derives its module directory by splitting $0 on "/",
rem so the path must use forward slashes. -x skips the #!/bin/sh header.
set "binDir=%~dp0"
set "binDir=!binDir:\=/!"
set "testProgram=perl -x -w "!binDir!runQaTests.pl""

if not defined testProgramFlags set "testProgramFlags=-nw"
set "explicitExe="
if defined QA_EXECUTABLE set "explicitExe=!QA_EXECUTABLE!"

rem ---- options ------------------------------------------------------------
rem cmd splits unquoted arguments at "=", so "--executable=x" arrives as two
rem arguments. Both forms (--executable x and "--executable=x") are accepted.
:parse_opts
if "%~1"=="" goto run_targets
set "opt=%~1"
if /i "!opt!"=="--executable" (
    set "explicitExe=%~2"
    shift & shift & goto parse_opts
)
if /i "!opt!"=="--srcdir" (
    set "testProgramFlags=!testProgramFlags! --srcdir=%~2"
    shift & shift & goto parse_opts
)
if /i "!opt:~0,13!"=="--executable=" (
    set "explicitExe=!opt:~13!"
    shift & goto parse_opts
)
if /i "!opt:~0,9!"=="--srcdir=" (
    set "testProgramFlags=!testProgramFlags! !opt!"
    shift & goto parse_opts
)
if /i "!opt!"=="--results" (
    set "qaResultsDirectory=%~2"
    shift & shift & goto parse_opts
)
if /i "!opt!"=="-qa" (
    set "qaSpecFile=%~2"
    shift & shift & goto parse_opts
)

rem ---- targets ------------------------------------------------------------
:run_targets
if "%~1"=="" (
    if not defined anyTarget call :help
    goto :eof
)
set "anyTarget=1"
set "target=%~1"
set "valid="
for %%T in (all clean clean_ngspice ngspice clean_hspice hspice clean_ads ads) do (
    if /i "!target!"=="%%T" set "valid=1"
)
if defined valid (
    call :!target!
) else (
    call :help
)
shift
goto run_targets


rem =========================================================================
:help
echo     Valid targets are:
echo.
echo     all                run tests and compare results for all simulators
echo.
echo     ngspice            run tests and compare results ngspice
echo.
echo     hspice             run tests and compare results hspice
echo.
echo     ads                run tests and compare results ads
echo.
echo     clean              remove all previously generated simulation results
echo.
echo     NOTE: if test results exist they are not resimulated
echo     NOTE: to force resimulation run "clean" first
goto :eof


rem =========================================================================
:run_test
set "simname=%~1"
set "localPlatform="
set "localVersion="
set "localVaVersion="

rem simulator executable for this simulator only (not for hspice/ads with "all")
set "simFlags=!testProgramFlags!"
set "exe=!explicitExe!"
if not defined exe if /i "%simname%"=="ngspice" set "exe=ngspice_con"
if defined exe set "simFlags=!simFlags! --executable=!exe!"
if defined exe (echo ****** simulator command: !exe!) else echo ****** simulator command: %simname%

for /f "usebackq tokens=1,* delims==" %%A in (`%testProgram% !simFlags! -s %simname% --tuple`) do (
    if "%%A"=="platform"  set "localPlatform=%%B"
    if "%%A"=="version"   set "localVersion=%%B"
    if "%%A"=="vaVersion" set "localVaVersion=%%B"
)

rem -lt/-lv start the simulator to get its version unless --version is
rem given; pass it (and the executable) so the GUI ngspice is never started
set "listFlags=!simFlags! --version=!localVersion! --vaVersion=!localVaVersion!"

echo.
echo ******
echo ****** %qaSpecFile% tests for %simname%
echo ****** ^(for version !localVersion! on platform !localPlatform!^)
echo ******

rem runQaTests.pl prints tests and variants space separated (like the sh
rem backticks, split them into words); both lists are the same for all runs
call :list_items tests -lt
call :list_items variants -lv

for %%T in (!tests!) do call :simulate_test "%%T"

rem compare against results of other versions/platforms already in results\
if not exist "%qaResultsDirectory%\%simname%\" goto :eof
for /d %%D in ("%qaResultsDirectory%\%simname%\*") do (
    for /d %%P in ("%%~fD\*") do (
        call :compare_version "%%~nxD" "%%~nxP"
    )
)
goto :eof


:simulate_test
set "test=%~1"
echo.
echo ****** Checking test ^(%simname%^): %test%
for %%V in (!variants!) do (
    %testProgram% !simFlags! -s %simname% -r -t %test% -var %%V --version=!localVersion! --vaVersion=!localVaVersion! --platform=!localPlatform! --results=%qaResultsDirectory% %qaSpecFile%
)
goto :eof


:compare_version
set "cmpVersion=%~1"
set "cmpPlatform=%~2"
rem skip the results that were just produced
if "!cmpVersion!"=="!localVersion!" if "!cmpPlatform!"=="!localPlatform!" goto :eof

echo.
echo ******
echo ****** Comparing previously run %qaSpecFile% tests for %simname%
echo ****** ^(for version !cmpVersion! on platform !cmpPlatform!^)
echo ******

for %%T in (!tests!) do call :compare_test "%%T"
goto :eof


:compare_test
set "test=%~1"
echo.
echo ****** Checking test ^(%simname%^): %test%
for %%V in (!variants!) do (
    %testProgram% -c !cmpVersion! !cmpPlatform! -s %simname% -t %test% -var %%V --version=!localVersion! --vaVersion=!localVaVersion! --platform=!cmpPlatform! --results=%qaResultsDirectory% %qaSpecFile%
)
goto :eof


rem collect the (whitespace separated) output of runQaTests.pl %2 into var %1
:list_items
set "%~1="
for /f "usebackq delims=" %%L in (`%testProgram% !listFlags! %~2 -s %simname% %qaSpecFile%`) do (
    set "%~1=!%~1! %%L"
)
goto :eof


rem =========================================================================
:ngspice
call :run_test ngspice
goto :eof

:hspice
call :run_test hspice
goto :eof

:ads
call :run_test ads
goto :eof

:all
call :ngspice
call :hspice
call :ads
goto :eof


rem =========================================================================
:clean
call :clean_ngspice
call :clean_hspice
call :clean_ads
goto :eof

:clean_ngspice
call :clean_sim ngspice
goto :eof

:clean_hspice
call :clean_sim hspice
goto :eof

:clean_ads
call :clean_sim ads
goto :eof

:clean_sim
if exist "%qaResultsDirectory%\%~1\" rd /s /q "%qaResultsDirectory%\%~1"
del /q "%~1Ckt*" 2>nul
goto :eof
