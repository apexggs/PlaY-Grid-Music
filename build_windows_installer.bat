@echo off
REM PlaY Grid - local Windows build + setup.exe
REM Needs: Flutter 3.47+, Visual Studio 2022 (Desktop development with C++),
REM        Rust (rustup.rs) and Inno Setup 6 (jrsoftware.org/isinfo.php)
setlocal
cd /d "%~dp0"

call flutter pub get || goto :err
cargo build --manifest-path native\quickjs_cipher\Cargo.toml --release || goto :err
copy /y native\quickjs_cipher\target\release\quickjs_cipher.dll quickjs_cipher.dll >nul
call dart tool\obfuscate_secrets.dart || goto :err
call flutter build windows --release || goto :err
copy /y quickjs_cipher.dll build\windows\x64\runner\Release\quickjs_cipher.dll >nul

set ISCC="%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not exist %ISCC% set ISCC="%ProgramFiles%\Inno Setup 6\ISCC.exe"
%ISCC% /DMyAppVersion=1.0.0 /DMyAppVersionNum=1.0.0.0 windows\installer.iss || goto :err

echo.
echo DONE: build\windows\installer\PlayGrid-Setup-v1.0.0.exe
pause
exit /b 0
:err
echo BUILD FAILED
pause
exit /b 1
