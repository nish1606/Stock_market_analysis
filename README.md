# 📊 Advanced Stock Market Analysis & Prediction System

![Version](https://img.shields.io/badge/version-2.0-blue)
![R](https://img.shields.io/badge/R-4.5.2-276DC3)
![License](https://img.shields.io/badge/license-MIT-green)

A comprehensive, enterprise-grade stock market analysis platform combining **technical analysis**, **quantitative trading strategies**, **machine learning**, and **time series forecasting** with beautiful interactive visualizations.

---

## 🎯 What This Project Does

This system performs **end-to-end stock market analysis** on a multi-stock portfolio using synthetic data. It's designed for:

- **Quantitative Analysts** - Backtest trading strategies with detailed metrics
- **Data Scientists** - Apply ML models to financial time series  
- **Traders** - Identify entry/exit points using 40+ technical indicators
- **Portfolio Managers** - Analyze risk-return profiles and correlations
- **Students & Researchers** - Learn financial analysis and R programming

### **Core Capabilities:**

1. **📈 Technical Analysis**
   - 40+ indicators: SMA, EMA, MACD, RSI, Bollinger Bands, Stochastic, ADX, ATR, OBV
   - Fibonacci retracement levels for support/resistance
   - Candlestick pattern recognition
   - Volume analysis with OBV

2. **⚠️ Risk Management**
   - Sharpe Ratio, Sortino Ratio, Calmar Ratio
   - Maximum Drawdown analysis
   - Value at Risk (VaR) & Conditional VaR (CVaR)
   - Win Rate, Profit Factor, Average Win/Loss

3. **🎯 Trading Strategy Backtesting**
   - MA Crossover Strategy (20/50 day)
   - RSI Overbought/Oversold Strategy
   - MACD Signal Line Crossover
   - Trade tracking with entry/exit signals
   - Performance vs Buy-and-Hold comparison

4. **🤖 Machine Learning**
   - Random Forest regression for price prediction
   - 5-day ahead forecasting
   - Feature importance ranking
   - RMSE & MAPE accuracy metrics
   - 10 technical indicators as features

5. **🔮 Time Series Forecasting**
   - Auto-ARIMA model selection
   - 30-day price forecasts
   - 95% confidence intervals
   - Trend and seasonality decomposition

6. **💼 Portfolio Analysis**
   - 5-stock multi-sector portfolio
   - Correlation matrix analysis
   - Risk-return scatter plots
   - Equal-weight optimization
   - Normalized performance comparison

7. **📊 Interactive Visualizations**
   - **Zoom** - Click and drag to zoom into any period
   - **Pan** - Shift + drag to move around
   - **Snapshot** - Download charts as high-res PNG
   - **Tooltips** - Hover for exact values at each point
   - **Toggle** - Click legend to show/hide series

---

## 📁 Project Structure

```
Stock_marekt_analysis/
│
├── src/                          # Source code
│   ├── analysis.R                # Full-featured analysis (15 visualizations)
│   ├── stock_analysis.R          # Streamlined version (5 charts + dashboard)
│   ├── generate_interactive_dashboard.R  # Plotly.js interactive charts
│   └── test.r                    # Quick test script
│
├── data/                         # Generated datasets
│   ├── stock_data_complete.csv   # Main stock with all indicators
│   ├── portfolio_data_complete.csv  # All 5 stocks
│   ├── correlation_matrix.csv    # Stock correlations
│   └── [8 more CSV files]
│
├── visualizations/               # Chart outputs (PNG)
│   ├── price_chart.png           # Price with moving averages
│   ├── fibonacci_retracement.png # Support/resistance levels
│   ├── rsi_chart.png             # RSI momentum indicator
│   └── [12 more PNG charts]
│
├── reports/                      # HTML dashboards
│   ├── analysis_report.html      # Professional static dashboard
│   └── interactive_dashboard.html  # Full Plotly.js interactive version
│
├── scripts/                      # Execution helpers
│   ├── run_analysis.bat          # Windows batch launcher
│   └── run.ps1                   # PowerShell launcher
│
├── README.md                     # This file
└── requirements.txt              # R package dependencies
```

---

## 🚀 Quick Start

### **Prerequisites**
- R >= 4.0.0
- RStudio (optional but recommended)
- 17 R packages (auto-installed on first run)

### **Run the Analysis**

**Option 1: Full Analysis (15 charts)**
```r
source("src/analysis.R")
```

**Option 2: Streamlined Analysis (5 charts + dashboard)**
```r
source("src/stock_analysis.R")
```

**Option 3: Interactive Dashboard**
```r
source("src/generate_interactive_dashboard.R")
```

### **View Results**
- Open `reports/analysis_report.html` in your browser
- Check `visualizations/` for all charts  
- Explore CSV files in `data/` for raw data

---

## 📊 Key Features

### **Technical Indicators (40+)**
- **Moving Averages:** SMA 10/20/50/200, EMA 12/26
- **Momentum:** RSI, Stochastic, MACD, ADX
- **Volatility:** Bollinger Bands, ATR, 20-day volatility
- **Volume:** OBV (On-Balance Volume)
- **Custom:** Fibonacci levels, Support/Resistance

### **Trading Strategies**
- **MA Crossover:** Buy when SMA20 > SMA50
- **RSI:** Buy when RSI < 30, Sell when RSI > 70
- **MACD:** Trade on MACD/Signal line crossovers

### **Machine Learning**
- Random Forest with 100 trees
- Predicts price 5 days ahead
- Feature importance analysis
- RMSE: ~55, MAPE: ~10%

### **Risk Metrics**
- Sharpe Ratio: 1.59
- Max Drawdown: -5.1%
- Win Rate: 54.7%
- VaR 95%: -1.87%

---

## 🎓 How to Use Interactive Dashboard

### **Zoom & Pan**
- **Zoom:** Click and drag to select area
- **Pan:** Shift + drag to move around
- **Reset:** Double-click anywhere

### **Download Charts**
- Click camera icon in toolbar
- Or click "📸 Snapshot" button
- Saves as 1200x600px PNG

### **Analyze Points**
- **Hover** over any point for exact values
- **Unified tooltips** show all series at once
- **Click legend** to hide/show individual lines

### **Navigation**
- Use tabs at top to switch sections
- 📊 Overview → 📈 Price → 📉 Indicators → 🎯 Strategies → 🤖 ML → 💼 Portfolio

---

## 📈 Sample Output

### **Risk Metrics**
```
Sharpe Ratio: 1.59
Maximum Drawdown: -5.12%
Win Rate: 54.72%
VaR 95%: -1.87%
```

### **Strategy Results**
```
MA Crossover: 12 trades, 58% win rate, 8.45% return
RSI Strategy: 24 trades, 54% win rate, 12.89% return
Buy & Hold: 15.32% return
```

### **ML Performance**
```
Test RMSE: 54.88
Test MAPE: 10.29%
Top Features: SMA_50, Volatility_20, RSI
```

---

## 🛠️ Customization

### **Modify Stock Parameters**
```r
# Edit src/analysis.R, line ~70
portfolio_stocks <- list(
  list(ticker = "TECH", initial = 100, drift = 0.0008, vol = 0.025)
)
```

### **Change Indicators**
```r
# Edit calculate_all_indicators() function
SMA_20 = SMA(Close, n = 20)  # Change n to your preference
```

### **Add New Strategy**
```r
# In backtest_strategy() function
Signal = case_when(
  your_buy_condition ~ 1,
  your_sell_condition ~ -1,
  TRUE ~ 0
)
```

---

## 📚 Dependencies

**Required R Packages (17):**
ggplot2, dplyr, tidyr, lubridate, zoo, scales, gridExtra, corrplot, plotly, quantmod, PerformanceAnalytics, TTR, forecast, tseries, randomForest, caret, reshape2

All auto-install on first run.

---

## 🎯 Use Cases

- **Students:** Learn R + financial analysis
- **Traders:** Backtest strategies safely
- **Researchers:** Benchmark algorithms
- **Data Scientists:** Practice time series ML
- **Portfolio Managers:** Risk analysis & reporting

---

## ⚠️ Disclaimer

**For educational purposes only. Not financial advice.**
- Uses synthetic data
- Past performance ≠ future results
- Consult licensed advisor before trading

---

## 📝 License

MIT License - Free to use, modify, and distribute.

---

**Made with ❤️ using R** • **Version 2.0** • **November 2025**
