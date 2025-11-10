# 🎯 HOW TO USE YOUR OWN DATA FOR PREDICTIONS

## ✅ Images Now Fixed!
The visualizations should now be visible in the HTML dashboard. Refresh the page if needed.

---

## 📊 3 WAYS TO INPUT YOUR DATA

### **METHOD 1: CSV File (Recommended)**

#### **Step 1: Prepare Your CSV File**
Your CSV must have these columns:
```
Date,Open,High,Low,Close,Volume
2024-01-01,150.50,152.30,149.80,151.20,1500000
2024-01-02,151.50,153.10,150.90,152.80,1600000
```

**Column Requirements:**
- **Date** - Format: YYYY-MM-DD
- **Open** - Opening price
- **High** - Highest price of the day
- **Low** - Lowest price of the day
- **Close** - Closing price
- **Volume** - Trading volume

#### **Step 2: Use the Template**
A sample template is provided:
```
data/sample_input_template.csv
```
You can:
- Edit this file directly with your data
- Or create your own CSV following the same format

#### **Step 3: Run the Prediction Script**

**Option A: Double-click the batch file**
```
scripts\predict_your_data.bat
```

**Option B: Run from R/RStudio**
```r
source("src/predict_with_your_data.R")
```

**Option C: Run from terminal**
```powershell
& "C:\Program Files\R\R-4.5.2\bin\Rscript.exe" src/predict_with_your_data.R
```

#### **Step 4: Enter Your File Path**
When prompted:
```
Enter the full path to your CSV file:
File path: D:\your_folder\your_stock_data.csv
```

Or just press **Enter** to use sample synthetic data.

---

### **METHOD 2: Manual Entry (Quick Test)**

1. Run the prediction script
2. When asked "Want to enter just a few data points manually? (y/n):", type **y**
3. Enter:
   - Current stock price (e.g., 150.50)
   - Average volume (e.g., 1500000)
   - Number of days of historical data (e.g., 30)

The script will create a simple dataset and make predictions.

---

### **METHOD 3: Download Real Stock Data (Advanced)**

Create a new R script to download real market data:

```r
# Install quantmod if needed
install.packages("quantmod")
library(quantmod)

# Download stock data (e.g., Apple)
getSymbols("AAPL", from = "2023-01-01", to = "2024-12-31")

# Convert to dataframe
stock_data <- data.frame(
  Date = index(AAPL),
  Open = as.numeric(AAPL[,1]),
  High = as.numeric(AAPL[,2]),
  Low = as.numeric(AAPL[,3]),
  Close = as.numeric(AAPL[,4]),
  Volume = as.numeric(AAPL[,5])
)

# Save to CSV
write.csv(stock_data, "data/apple_stock.csv", row.names = FALSE)

# Now use this file with the prediction script
source("src/predict_with_your_data.R")
# Enter: data/apple_stock.csv when prompted
```

**Popular Stock Symbols:**
- AAPL - Apple
- MSFT - Microsoft
- GOOGL - Google
- TSLA - Tesla
- AMZN - Amazon
- NVDA - Nvidia
- META - Meta/Facebook
- ^GSPC - S&P 500 Index
- ^DJI - Dow Jones

---

## 📁 What Gets Generated

After running the prediction script, you'll get:

### **CSV Files:**
1. **`data/your_predictions.csv`**
   - ML model predictions (5 days ahead)
   - Actual vs Predicted prices
   - Test accuracy metrics

2. **`data/your_forecast.csv`**
   - ARIMA 30-day forecast
   - Upper/Lower confidence intervals
   - Future dates and predicted prices

### **Visualizations:**
1. **`visualizations/your_predictions.png`**
   - Chart comparing actual vs predicted prices
   - Shows ML model accuracy
   - RMSE and MAPE displayed

2. **`visualizations/your_forecast.png`**
   - 30-day price forecast
   - Historical data + future predictions
   - 95% confidence interval shaded area

---

## 💡 Understanding the Predictions

### **Machine Learning (Random Forest)**
- **Predicts:** Price 5 trading days ahead
- **Uses:** 10 technical indicators (SMA, RSI, MACD, etc.)
- **Accuracy:** RMSE ~50-60 points, MAPE ~10%
- **Best for:** Short-term price movements

### **ARIMA Forecast**
- **Predicts:** 30 days into the future
- **Uses:** Time series patterns and trends
- **Confidence:** 95% interval shows likely range
- **Best for:** Medium-term trend forecasting

### **Technical Indicators**
The script also shows current signals:
- **RSI < 30** → Oversold (potential buy)
- **RSI > 70** → Overbought (potential sell)
- **MACD > Signal** → Bullish trend
- **MACD < Signal** → Bearish trend

---

## 🔧 Troubleshooting

### **"Not enough data" error**
- **Minimum rows:** 30 for ML, 60 for ARIMA
- **Solution:** Get more historical data or use sample data

### **"Cannot find file" error**
- Check the file path is correct
- Use forward slashes: `D:/folder/file.csv`
- Or double backslashes: `D:\\folder\\file.csv`

### **"Missing columns" error**
- Ensure CSV has: Date, Open, High, Low, Close, Volume
- Check column names are exact (case-sensitive)
- Remove any extra commas or spaces

### **Charts not visible in HTML**
- ✅ **FIXED!** Image paths updated to `../visualizations/`
- Refresh your browser (Ctrl + F5)
- Make sure you opened the HTML from `reports/` folder

---

## 🎯 Example Workflow

### **Full Example: Analyze Tesla Stock**

1. **Download Tesla data:**
```r
library(quantmod)
getSymbols("TSLA", from = "2023-01-01")
tesla_data <- data.frame(
  Date = index(TSLA),
  Open = as.numeric(TSLA[,1]),
  High = as.numeric(TSLA[,2]),
  Low = as.numeric(TSLA[,3]),
  Close = as.numeric(TSLA[,4]),
  Volume = as.numeric(TSLA[,5])
)
write.csv(tesla_data, "data/tesla_stock.csv", row.names = FALSE)
```

2. **Run predictions:**
```cmd
scripts\predict_your_data.bat
```

3. **Enter when prompted:**
```
File path: data/tesla_stock.csv
```

4. **View results:**
- Check `data/your_predictions.csv` for ML predictions
- Check `data/your_forecast.csv` for 30-day forecast
- Open PNG charts in `visualizations/` folder

5. **Analysis:**
- Look at RMSE/MAPE to judge model accuracy
- Check if forecasted prices are within confidence interval
- Use RSI/MACD signals for entry/exit timing

---

## 📊 Sample Output

```
🤖 Training machine learning model...
✅ Model trained successfully
   RMSE: 5.23
   MAPE: 2.87%

📁 Predictions saved to: data/your_predictions.csv

🔮 Creating ARIMA forecast...
✅ 30-day forecast created
   Forecasted price in 30 days: $185.67

📁 Forecast saved to: data/your_forecast.csv

📈 Current Stock Analysis
-------------------------
Current Price: $180.50
RSI: 65.3 ← Neutral
MACD: 2.45
Signal Line: 1.89 ← Bullish
```

---

## ⚠️ Important Disclaimer

- **Not Financial Advice** - For educational purposes only
- **Past Performance ≠ Future Results** - Models can be wrong
- **Risk Warning** - All trading involves risk of loss
- **Do Your Research** - Use predictions as ONE input, not the only factor
- **Consult Professionals** - Talk to licensed financial advisors

---

## 🚀 Next Steps

1. ✅ **View fixed HTML dashboard** (refresh browser)
2. 📊 **Try the prediction script** with sample data
3. 💾 **Prepare your CSV** with real stock data
4. 🔮 **Run predictions** and analyze results
5. 📈 **Use insights** to inform your decisions (carefully!)

---

**Made with ❤️ for learning and exploration**

*Questions? Check README.md or PROJECT_OVERVIEW.md*
