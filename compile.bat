@echo off
setlocal

:MENU
cls
echo Vajra 2.1 Compilation System
echo ============================
echo 1. Development Build (Fast, with debug info)
echo 2. Production Build (Optimized, requires x64 Native Tools prompt)
echo.
set /p choice="Select build type (1/2): "

if "%choice%"=="1" goto DEV
if "%choice%"=="2" goto PROD
goto MENU

:DEV
echo.
echo === Development Build ===
call v -g main.v -o bin\vajra21.exe
if %errorlevel% neq 0 goto ERROR
echo.
echo Compilation successful! Executable: bin\vajra21.exe
pause
exit /b

:PROD
echo.
echo === Production Build (Optimized) ===
call v -prod -cc msvc main.v -o bin\vajra21.exe
if %errorlevel% neq 0 goto ERROR
echo.
echo Compilation successful! Executable: bin\vajra21.exe
echo.
echo Testing UCI protocol...
(
echo uci
echo isready
echo position startpos
echo go depth 7
echo quit
) | bin\vajra21.exe
echo.
pause
exit /b

:ERROR
echo.
echo === Build Failed! ===
pause
exit /b 1
