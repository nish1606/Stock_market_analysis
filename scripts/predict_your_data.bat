@echo off
echo ========================================
echo  Stock Market Prediction - Your Data
echo ========================================
echo.
echo This script will:
echo  1. Ask you to provide your CSV file path
echo  2. Calculate technical indicators
echo  3. Train ML model on your data
echo  4. Generate predictions and forecasts
echo  5. Create visualizations
echo.
echo Sample CSV template is in: data\sample_input_template.csv
echo.
echo Press any key to start...
pause >nul

"C:\Program Files\R\R-4.5.2\bin\Rscript.exe" src\predict_with_your_data.R

echo.
echo ========================================
echo  Analysis Complete!
echo ========================================
echo.
echo Check these folders for outputs:
echo  - data\ (CSV predictions)
echo  - visualizations\ (PNG charts)
echo.
pause
