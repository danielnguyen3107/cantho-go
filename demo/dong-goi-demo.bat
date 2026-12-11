@echo off
rem Chay tren MAY DEV (co Flutter), trong thu muc cantho_go.
rem Tao thu muc CanThoGo-demo gom: web\ + chay-demo.bat + serve.ps1, roi nen thanh .zip
cd /d "%~dp0\.."
if not exist env.json (echo Thieu env.json & pause & exit /b 1)
call flutter build web --release --dart-define-from-file=env.json || (echo Build loi & pause & exit /b 1)
if exist CanThoGo-demo rmdir /s /q CanThoGo-demo
mkdir CanThoGo-demo
xcopy /e /i /q build\web CanThoGo-demo\web >nul
copy /y demo\chay-demo.bat CanThoGo-demo\ >nul
copy /y demo\serve.ps1 CanThoGo-demo\ >nul
copy /y demo\HUONG-DAN.txt CanThoGo-demo\ >nul
powershell -NoProfile -Command "Compress-Archive -Path 'CanThoGo-demo\*' -DestinationPath 'CanThoGo-demo.zip' -Force"
echo.
echo Xong: CanThoGo-demo.zip  (chep file nay sang laptop bao cao)
pause
