@echo off
setlocal
echo ===================================================
echo   VoiceTranslator API - Publish to Desktop
echo ===================================================

set "PROJECT_DIR=%~dp0"
if exist "E:\brain\workspace\tools\dotnet\dotnet.exe" set "PATH=E:\brain\workspace\tools\dotnet;%PATH%"

set "DESKTOP_DIR=%USERPROFILE%\OneDrive\Desktop"
if not exist "%DESKTOP_DIR%" set "DESKTOP_DIR=%USERPROFILE%\Desktop"

set "PUBLISH_TARGET=%DESKTOP_DIR%\All_Publish"
set "ZIP_TARGET=%DESKTOP_DIR%\All_Publish.zip"

echo [1/4] Restoring and Publishing in Release mode...
dotnet publish "%PROJECT_DIR%VoiceTranslator.Api\VoiceTranslator.Api.csproj" -c Release -o "%PUBLISH_TARGET%" /p:UseAppHost=false
if %errorlevel% neq 0 (
    echo.
    echo [ERROR] Dotnet publish failed!
    pause
    exit /b %errorlevel%
)

echo [2/4] Setting up web.config and logs folder...
powershell -NoProfile -Command "New-Item -ItemType Directory -Path '%PUBLISH_TARGET%\logs' -Force | Out-Null"

echo [3/4] Creating All_Publish.zip on Desktop...
if exist "%ZIP_TARGET%" del /f /q "%ZIP_TARGET%"
powershell -NoProfile -Command "Compress-Archive -Path '%PUBLISH_TARGET%\*' -DestinationPath '%ZIP_TARGET%' -Force"

echo.
echo ===================================================
echo   SUCCESS! 
echo   Folder: %PUBLISH_TARGET%
echo   Zip:    %ZIP_TARGET%
echo ===================================================
echo.
pause
