@echo off
setlocal
cd /d "%~dp0"
set "PROJECT_DIR=%~dp0"
set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"
call A:\Tools\Godot\godot.cmd --path "%PROJECT_DIR%" %*
