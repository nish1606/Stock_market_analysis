# ============================================================================
# Custom Data Input for Stock Market Prediction
# ============================================================================
# This script allows you to:
# 1. Load your own CSV stock data
# 2. Make predictions using the trained ML model
# 3. Generate forecasts and visualizations
# ============================================================================

# Setup
suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(TTR)
  library(randomForest)
  library(forecast)
})

cat("\n")
cat("=" , rep("=", 70), "\n", sep = "")
cat("   📊 STOCK MARKET PREDICTION - CUSTOM DATA INPUT\n")
cat("=" , rep("=", 70), "\n", sep = "")
cat("\n")

# ============================================================================
# OPTION 1: Load Data from CSV File
# ============================================================================
cat("📁 OPTION 1: Load Your Own CSV File\n")
cat("-----------------------------------\n")
cat("Your CSV file should have these columns:\n")
cat("  - Date (YYYY-MM-DD format)\n")
cat("  - Open, High, Low, Close, Volume\n")
cat("\n")
cat("Example CSV format:\n")
cat("  Date,Open,High,Low,Close,Volume\n")
cat("  2023-01-01,100.5,102.3,99.8,101.2,1500000\n")
cat("  2023-01-02,101.5,103.1,100.9,102.8,1600000\n")
cat("\n")

# Prompt for file path
cat("Enter the full path to your CSV file (or press Enter to use sample data):\n")
user_file <- readline(prompt = "File path: ")

if (nchar(user_file) > 0 && file.exists(user_file)) {
  cat("\n✅ Loading data from:", user_file, "\n")
  stock_data <- read.csv(user_file)
  stock_data$Date <- as.Date(stock_data$Date)
  cat("✅ Loaded", nrow(stock_data), "rows of data\n\n")
} else {
  cat("\n⚠️  Using sample synthetic data instead\n\n")
  
  # Generate sample data
  dates <- seq.Date(as.Date("2022-01-01"), as.Date("2023-12-31"), by = "day")
  dates <- dates[!weekdays(dates) %in% c("Saturday", "Sunday")]
  n <- length(dates)
  
  returns <- rnorm(n, mean = 0.0008, sd = 0.025)
  close <- 100 * cumprod(1 + returns)
  
  stock_data <- data.frame(
    Date = dates,
    Ticker = "SAMPLE",
    Open = close * (1 + rnorm(n, 0, 0.003)),
    Close = close,
    Volume = round(abs(rnorm(n, mean = 1000000, sd = 300000)))
  ) %>%
    mutate(
      High = pmax(Open, Close) * (1 + abs(rnorm(n, 0.008, 0.003))),
      Low = pmin(Open, Close) * (1 - abs(rnorm(n, 0.008, 0.003)))
    )
  
  cat("✅ Generated", nrow(stock_data), "rows of sample data\n\n")
}

# ============================================================================
# OPTION 2: Manual Data Entry (for testing)
# ============================================================================
cat("📝 OPTION 2: Quick Test with Manual Entry\n")
cat("------------------------------------------\n")
cat("Want to enter just a few data points manually? (y/n): ")
manual_entry <- tolower(readline())

if (manual_entry == "y") {
  cat("\nEnter current stock price: $")
  current_price <- as.numeric(readline())
  
  cat("Enter average volume: ")
  avg_volume <- as.numeric(readline())
  
  cat("Enter number of days of historical data you have: ")
  n_days <- as.numeric(readline())
  
  # Create simple dataset
  dates <- seq.Date(Sys.Date() - n_days, Sys.Date() - 1, by = "day")
  
  stock_data <- data.frame(
    Date = dates,
    Close = seq(current_price * 0.9, current_price, length.out = n_days),
    Volume = rep(avg_volume, n_days)
  ) %>%
    mutate(
      Open = Close * 0.99,
      High = Close * 1.01,
      Low = Close * 0.99
    )
  
  cat("\n✅ Created", nrow(stock_data), "days of data based on your input\n\n")
}

# ============================================================================
# Calculate Technical Indicators
# ============================================================================
cat("🔧 Calculating technical indicators...\n")

calculate_indicators <- function(df) {
  df %>%
    arrange(Date) %>%
    mutate(
      SMA_10 = SMA(Close, n = 10),
      SMA_20 = SMA(Close, n = 20),
      SMA_50 = SMA(Close, n = 50),
      EMA_12 = EMA(Close, n = 12),
      EMA_26 = EMA(Close, n = 26),
      MACD = EMA_12 - EMA_26,
      Signal_Line = EMA(MACD, n = 9),
      RSI = RSI(Close, n = 14),
      BB_Upper = BBands(Close, n = 20)[, "up"],
      BB_Lower = BBands(Close, n = 20)[, "dn"],
      BB_Position = (Close - BB_Lower) / pmax(BB_Upper - BB_Lower, 0.01),
      Daily_Return = ROC(Close, n = 1, type = "discrete") * 100,
      Volatility_20 = runSD(Daily_Return, n = 20),
      Momentum_10 = momentum(Close, n = 10)
    )
}

stock_data <- calculate_indicators(stock_data)
cat("✅ Calculated indicators\n\n")

# ============================================================================
# Train Machine Learning Model
# ============================================================================
cat("🤖 Training machine learning model...\n")

ml_data <- stock_data %>%
  select(Date, Close, SMA_10, SMA_20, SMA_50, RSI, MACD, 
         BB_Position, Volatility_20, Volume, Momentum_10) %>%
  mutate(Target = lead(Close, 5)) %>%
  na.omit()

if (nrow(ml_data) > 30) {
  train_size <- floor(0.8 * nrow(ml_data))
  train_data <- ml_data[1:train_size, ]
  test_data <- ml_data[(train_size + 1):nrow(ml_data), ]
  
  # Train Random Forest
  rf_model <- randomForest(
    Target ~ SMA_10 + SMA_20 + SMA_50 + RSI + MACD + 
             BB_Position + Volatility_20 + Volume + Momentum_10,
    data = train_data,
    ntree = 100,
    importance = TRUE
  )
  
  # Make predictions
  test_data$Predicted <- predict(rf_model, test_data)
  
  # Calculate accuracy
  rmse <- sqrt(mean((test_data$Target - test_data$Predicted)^2))
  mape <- mean(abs((test_data$Target - test_data$Predicted) / test_data$Target)) * 100
  
  cat("✅ Model trained successfully\n")
  cat("   RMSE:", round(rmse, 2), "\n")
  cat("   MAPE:", round(mape, 2), "%\n\n")
  
  # Save predictions
  write.csv(test_data, "data/your_predictions.csv", row.names = FALSE)
  cat("📁 Predictions saved to: data/your_predictions.csv\n\n")
  
  # ============================================================================
  # Visualize Predictions
  # ============================================================================
  cat("📊 Creating prediction visualization...\n")
  
  pred_plot <- ggplot() +
    geom_line(data = test_data, aes(x = Date, y = Target, color = "Actual"), size = 1.2) +
    geom_line(data = test_data, aes(x = Date, y = Predicted, color = "Predicted"), 
              size = 1, linetype = "dashed") +
    scale_color_manual(values = c("Actual" = "#2c3e50", "Predicted" = "#e74c3c")) +
    theme_minimal() +
    labs(
      title = "Machine Learning Price Prediction (Your Data)",
      subtitle = sprintf("RMSE: %.2f | MAPE: %.2f%%", rmse, mape),
      x = "Date",
      y = "Price ($)",
      color = ""
    ) +
    theme(
      plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
      plot.subtitle = element_text(hjust = 0.5, size = 10),
      legend.position = "bottom"
    )
  
  ggsave("visualizations/your_predictions.png", pred_plot, width = 12, height = 6, dpi = 300)
  cat("✅ Prediction chart saved to: visualizations/your_predictions.png\n\n")
  
} else {
  cat("⚠️  Not enough data for ML training (need at least 30 rows)\n\n")
}

# ============================================================================
# ARIMA Forecast
# ============================================================================
cat("🔮 Creating ARIMA forecast...\n")

if (nrow(stock_data) > 60) {
  ts_data <- ts(stock_data$Close, frequency = 252)
  arima_model <- auto.arima(ts_data, seasonal = FALSE, stepwise = TRUE)
  
  forecast_result <- forecast(arima_model, h = 30)
  
  forecast_df <- data.frame(
    Date = seq.Date(max(stock_data$Date) + 1, length.out = 30, by = "day"),
    Forecast = as.numeric(forecast_result$mean),
    Lower_95 = as.numeric(forecast_result$lower[, 2]),
    Upper_95 = as.numeric(forecast_result$upper[, 2])
  )
  
  cat("✅ 30-day forecast created\n")
  cat("   Forecasted price in 30 days: $", round(tail(forecast_df$Forecast, 1), 2), "\n\n")
  
  # Save forecast
  write.csv(forecast_df, "data/your_forecast.csv", row.names = FALSE)
  cat("📁 Forecast saved to: data/your_forecast.csv\n\n")
  
  # ============================================================================
  # Visualize Forecast
  # ============================================================================
  cat("📊 Creating forecast visualization...\n")
  
  recent_data <- tail(stock_data, 60)
  
  forecast_plot <- ggplot() +
    geom_line(data = recent_data, aes(x = Date, y = Close), 
              color = "#2c3e50", size = 1.2) +
    geom_line(data = forecast_df, aes(x = Date, y = Forecast), 
              color = "#3498db", size = 1, linetype = "dashed") +
    geom_ribbon(data = forecast_df, 
                aes(x = Date, ymin = Lower_95, ymax = Upper_95),
                fill = "#3498db", alpha = 0.2) +
    theme_minimal() +
    labs(
      title = "30-Day Price Forecast (Your Data)",
      subtitle = "Historical Data + ARIMA Forecast with 95% Confidence Interval",
      x = "Date",
      y = "Price ($)"
    ) +
    theme(
      plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
      plot.subtitle = element_text(hjust = 0.5, size = 10)
    )
  
  ggsave("visualizations/your_forecast.png", forecast_plot, width = 12, height = 6, dpi = 300)
  cat("✅ Forecast chart saved to: visualizations/your_forecast.png\n\n")
  
} else {
  cat("⚠️  Not enough data for ARIMA forecast (need at least 60 rows)\n\n")
}

# ============================================================================
# Current Stock Analysis
# ============================================================================
cat("📈 Current Stock Analysis\n")
cat("-------------------------\n")

current_price <- tail(stock_data$Close, 1)
current_rsi <- tail(na.omit(stock_data$RSI), 1)
current_macd <- tail(na.omit(stock_data$MACD), 1)
current_signal <- tail(na.omit(stock_data$Signal_Line), 1)

cat("Current Price: $", round(current_price, 2), "\n")
cat("RSI:", round(current_rsi, 1), "")

if (current_rsi < 30) {
  cat(" ← OVERSOLD (Potential Buy)\n")
} else if (current_rsi > 70) {
  cat(" ← OVERBOUGHT (Potential Sell)\n")
} else {
  cat(" ← Neutral\n")
}

cat("MACD:", round(current_macd, 2), "\n")
cat("Signal Line:", round(current_signal, 2), "")

if (current_macd > current_signal) {
  cat(" ← Bullish\n")
} else {
  cat(" ← Bearish\n")
}

# ============================================================================
# Summary Report
# ============================================================================
cat("\n")
cat("=" , rep("=", 70), "\n", sep = "")
cat("   ✅ ANALYSIS COMPLETE\n")
cat("=" , rep("=", 70), "\n", sep = "")
cat("\n")
cat("📂 Output Files:\n")
cat("  - data/your_predictions.csv (ML predictions)\n")
cat("  - data/your_forecast.csv (30-day forecast)\n")
cat("  - visualizations/your_predictions.png (ML chart)\n")
cat("  - visualizations/your_forecast.png (Forecast chart)\n")
cat("\n")
cat("💡 Next Steps:\n")
cat("  1. Review the CSV files for detailed predictions\n")
cat("  2. Check the PNG charts in visualizations/ folder\n")
cat("  3. Use predictions to inform trading decisions\n")
cat("  4. Run this script again with new data anytime\n")
cat("\n")
