@echo off
echo Running Stock Market Analysis...
echo.
"C:\Program Files\R\R-4.5.2\bin\Rscript.exe" "%~dp0stock_analysis.R"
echo.
echo Analysis complete! Check the output files in this folder.
pause
