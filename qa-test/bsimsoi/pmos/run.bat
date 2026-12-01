@echo off
rem Windows port of "run": cleans and runs the CMC QA tests of this
rem directory for one simulator and writes the log to cmcqa_<sim>.log.
rem   Usage: run.bat [simulator]   (default: ngspice)
rem   An executable whose name starts with "ngspice" (ngspice_con,
rem   C:\build\ngspice_con.exe, ...) runs the ngspice tests with it.
setlocal EnableExtensions
rem work in the directory of this script (qaSpec, results, log are relative)
cd /d "%~dp0"

set "simulator=%~1"
if "%simulator%"=="" set "simulator=ngspice"

set "simname=%~n1"
if defined simname if /i not "%~1"=="ngspice" if /i "%simname:~0,7%"=="ngspice" (
    set "QA_EXECUTABLE=%~1"
    set "simulator=ngspice"
)

rem There is no "tee" on Windows: perl (needed anyway) prints to screen and log.
call "%~dp0..\..\bin\run_cmc_check.bat" clean_%simulator% %simulator% 2>&1 | perl -ne "BEGIN{$|=1; open L, '>', shift or die} print; print L $_" cmcqa_%simulator%.log
