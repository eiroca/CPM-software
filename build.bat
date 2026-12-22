@echo off
setlocal EnableExtensions EnableDelayedExpansion

rem Build CP/M binaries with Retro Assembler on Windows.
rem
rem Usage:
rem   build.bat                         build every project (prog and utility)
rem   build.bat helloworld              build only the given project(s)
rem   build.bat prog\helloworld utility\cpudiag
rem   build.bat clean                   remove generated output and artifacts
rem   build.bat -h | --help             show this help
rem
rem Environment:
rem   RETROASSEMBLER  assembler executable (default: retroassembler)
rem   BUILD_PATH      output base directory (default: .\output)
rem
rem Output: %BUILD_PATH%\CPM-software\<project>\<project>.com

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
if not defined RETROASSEMBLER set "RETROASSEMBLER=retroassembler"
if not defined BUILD_PATH set "BUILD_PATH=.\output"
if "%BUILD_PATH:~-1%"=="\" set "BUILD_PATH=%BUILD_PATH:~0,-1%"
set "OUT_ROOT=%BUILD_PATH%\CPM-software"

if "%~1"=="" goto build_all

if /i "%~1"=="-h" goto usage
if /i "%~1"=="--help" goto usage
if /i "%~1"=="clean" goto clean

:target_loop
if "%~1"=="" goto finish
call :handle_target "%~1"
shift
goto target_loop

:build_all
for /d %%D in ("%ROOT%\prog\*") do call :build_one "%%~fD"
for /d %%D in ("%ROOT%\utility\*") do call :build_one "%%~fD"
goto finish

:handle_target
set "TARGET=%~1"
if exist "%ROOT%\%TARGET%\" (
	call :build_one "%ROOT%\%TARGET%"
	exit /b 0
)
if exist "%TARGET%\" (
	call :build_one "%TARGET%"
	exit /b 0
)
if exist "%ROOT%\prog\%TARGET%\" (
	call :build_one "%ROOT%\prog\%TARGET%"
	exit /b 0
)
if exist "%ROOT%\utility\%TARGET%\" (
	call :build_one "%ROOT%\utility\%TARGET%"
	exit /b 0
)
echo error: not a directory or known project: %TARGET% 1>&2
set "BUILD_FAILED=1"
exit /b 0

:build_one
set "DIR=%~1"
if "%DIR:~-1%"=="\" set "DIR=%DIR:~0,-1%"
for %%I in ("%DIR%") do set "NAME=%%~nxI"
if not exist "%DIR%\%NAME%.8080.asm" (
	echo error: missing source: %DIR%\%NAME%.8080.asm 1>&2
	set "BUILD_FAILED=1"
	exit /b 0
)

echo ^>^> %NAME%
pushd "%DIR%"
call "%RETROASSEMBLER%" -x "%NAME%.8080.asm"
set "ASM_RC=%ERRORLEVEL%"
popd
if not "%ASM_RC%"=="0" (
	echo error: assembler failed for %NAME% 1>&2
	set "BUILD_FAILED=1"
	exit /b 0
)

if not exist "%OUT_ROOT%\%NAME%" mkdir "%OUT_ROOT%\%NAME%"
if not exist "%OUT_ROOT%\%NAME%" (
	echo error: cannot create output directory: %OUT_ROOT%\%NAME% 1>&2
	set "BUILD_FAILED=1"
	exit /b 0
)
if exist "%OUT_ROOT%\%NAME%\%NAME%.com" del /q "%OUT_ROOT%\%NAME%\%NAME%.com"
move /y "%DIR%\%NAME%.bin" "%OUT_ROOT%\%NAME%\%NAME%.com" >nul
if errorlevel 1 (
	echo error: cannot write output for %NAME% 1>&2
	set "BUILD_FAILED=1"
	exit /b 0
)
echo     -^> %OUT_ROOT%\%NAME%\%NAME%.com
exit /b 0

:clean
if exist "%OUT_ROOT%" rmdir /s /q "%OUT_ROOT%"
for %%F in ("%ROOT%\prog\*.com" "%ROOT%\utility\*.com") do (
	if exist "%%~fF" del /q "%%~fF"
)
for /d %%D in ("%ROOT%\prog\*" "%ROOT%\utility\*") do (
	if exist "%%~fD\*.bin" del /q "%%~fD\*.bin"
)
goto finish

:usage
echo Usage: build.bat [project ... ^| clean ^| -h ^| --help]
echo   Build every project in prog\ and utility\ when no project is given.
echo   Output goes to %%BUILD_PATH%%\CPM-software^\<project^\>^\<project^.com
echo   BUILD_PATH defaults to .\output
exit /b 0

:finish
if defined BUILD_FAILED exit /b 1
exit /b 0
