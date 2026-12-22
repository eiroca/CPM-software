@echo off
setlocal EnableExtensions EnableDelayedExpansion

rem Build CP/M binaries with Retro Assembler on Windows.
rem
rem Usage:
rem   build.bat                         build every project (from PROJECT_DIRS)
rem   build.bat helloworld              build only the given project(s)
rem   build.bat utility\cpudiag         utility\cpudiag
rem   build.bat clean                   remove generated output and artifacts
rem   build.bat -h | --help             show this help
rem
rem Environment:
rem   RETROASSEMBLER  assembler executable (default: retroassembler)
rem   BUILD_PATH      output base directory (default: .\dist)
rem   PROJECT_DIRS    project base directories, space-separated and
rem                   relative to the repository root (default: prog utility)
rem
rem Output: %BUILD_PATH%\<sezione>\<project>.com

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
if not defined RETROASSEMBLER set "RETROASSEMBLER=retroassembler"
if not defined BUILD_PATH set "BUILD_PATH=.\dist"
if "%BUILD_PATH:~-1%"=="\" set "BUILD_PATH=%BUILD_PATH:~0,-1%"
if not defined PROJECT_DIRS set "PROJECT_DIRS=prog utility"
set "OUT_ROOT=%BUILD_PATH%"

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
for %%B in (%PROJECT_DIRS%) do (
	if exist "%ROOT%\%%~B\" (
		for /d %%D in ("%ROOT%\%%~B\*") do call :build_one "%%~fD"
	) else (
		if exist "%%~B\" for /d %%D in ("%%~B\*") do call :build_one "%%~fD"
	)
)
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
for %%B in (%PROJECT_DIRS%) do (
	if exist "%ROOT%\%%~B\%TARGET%\" (
		call :build_one "%ROOT%\%%~B\%TARGET%"
		exit /b 0
	)
	if exist "%%~B\%TARGET%\" (
		call :build_one "%%~B\%TARGET%"
		exit /b 0
	)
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

set "PARENT="
for %%I in ("%DIR%\..") do set "PARENT=%%~fI"
set "SECTION="
set "RELPARENT=!PARENT:%ROOT%=!"
if /i not "!PARENT!"=="!RELPARENT!" (
	for %%I in ("!RELPARENT!") do set "SECTION=%%~nxI"
	if "!RELPARENT:~0,1!"=="\" set "SECTION=!RELPARENT:~1!"
) else (
	for %%I in ("%PARENT%") do set "SECTION=%%~nxI"
)
set "OUTDIR=%OUT_ROOT%\%SECTION%"

if not exist "%OUTDIR%" mkdir "%OUTDIR%"
if not exist "%OUTDIR%" (
	echo error: cannot create output directory: %OUTDIR% 1>&2
	set "BUILD_FAILED=1"
	exit /b 0
)
if exist "%OUTDIR%\%NAME%.com" del /q "%OUTDIR%\%NAME%.com"
move /y "%DIR%\%NAME%.bin" "%OUTDIR%\%NAME%.com" >nul
if errorlevel 1 (
	echo error: cannot write output for %NAME% 1>&2
	set "BUILD_FAILED=1"
	exit /b 0
)
echo     -^> %OUTDIR%\%NAME%.com
exit /b 0

:clean
if exist "%OUT_ROOT%" rmdir /s /q "%OUT_ROOT%"
for %%B in (%PROJECT_DIRS%) do (
	if exist "%ROOT%\%%~B\" (
		call :clean_base "%ROOT%\%%~B"
	) else (
		call :clean_base "%%~B"
	)
)
goto finish

:clean_base
if exist "%~1\" (
	for %%F in ("%~1\*.com") do if exist "%%~fF" del /q "%%~fF"
	for /d %%D in ("%~1\*") do if exist "%%~fD\*.bin" del /q "%%~fD\*.bin"
)
exit /b 0

:usage
echo Usage: build.bat [project ... ^| clean ^| -h ^| --help]
echo   Build every project in the PROJECT_DIRS directories when no project is given.
echo   PROJECT_DIRS defaults to "prog utility".
echo   Output goes to %%BUILD_PATH%%^\<sezione^\>^\<project^.com
echo   BUILD_PATH defaults to .\dist
exit /b 0

:finish
if defined BUILD_FAILED exit /b 1
exit /b 0
