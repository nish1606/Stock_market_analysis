# ============================================================================
# Stock Market Analysis - Professional Dashboard Version
# ============================================================================

# Setup user library (no admin required)
user_lib <- Sys.getenv("R_LIBS_USER")
dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(user_lib, .libPaths()))

# Load required packages
suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(tidyr)
  library(lubridate)
  library(zoo)
  library(quantmod)
  library(PerformanceAnalytics)
  library(TTR)
  library(forecast)
  library(randomForest)
})

set.seed(12345)

# -------------------------
# 1. Generate Synthetic Portfolio Data
# -------------------------
generate_stock_data <- function(ticker, start_date, end_date, initial_price = 100, drift = 0.0005, volatility = 0.02) {
  all_dates <- seq.Date(as.Date(start_date), as.Date(end_date), by = "day")
  trading_dates <- all_dates[!weekdays(all_dates) %in% c("Saturday", "Sunday")]
  n <- length(trading_dates)
  returns <- rnorm(n, mean = drift, sd = volatility)
  close <- initial_price * cumprod(1 + returns)
  open <- close * (1 + rnorm(n, 0, 0.003))
  high <- pmax(open, close) * (1 + abs(rnorm(n, 0.008, 0.003)))
  low  <- pmin(open, close) * (1 - abs(rnorm(n, 0.008, 0.003)))
  volume <- round(pmax(1, rnorm(n, mean = 1e6, sd = 3e5)))
  data.frame(Date = trading_dates, Ticker = ticker, Open = open, High = high, Low = low, Close = close, Volume = volume)
}

portfolio_defs <- list(
  list(ticker = "TECH", initial = 100, drift = 0.0008, vol = 0.025),
  list(ticker = "FINANCE", initial = 150, drift = 0.0005, vol = 0.020),
  list(ticker = "ENERGY", initial = 80, drift = 0.0003, vol = 0.030),
  list(ticker = "HEALTHCARE", initial = 120, drift = 0.0006, vol = 0.018),
  list(ticker = "RETAIL", initial = 90, drift = 0.0004, vol = 0.022)
)

portfolio_data <- bind_rows(lapply(portfolio_defs, function(x) {
  generate_stock_data(x$ticker, "2022-01-01", "2023-12-31", x$initial, x$drift, x$vol)
}))

message("✓ Generated portfolio with ", length(unique(portfolio_data$Ticker)), " tickers")

# -------------------------
# 2. Calculate Technical Indicators
# -------------------------
calculate_all_indicators <- function(df) {
  df <- df %>% arrange(Date)
  close <- df$Close
  high <- df$High
  low <- df$Low
  vol <- df$Volume

  sma10 <- SMA(close, n = 10)
  sma20 <- SMA(close, n = 20)
  sma50 <- SMA(close, n = 50)
  ema12 <- EMA(close, n = 12)
  ema26 <- EMA(close, n = 26)

  macd_list <- MACD(close, nFast = 12, nSlow = 26, nSig = 9)
  bb <- BBands(close, n = 20, sd = 2)
  rsi14 <- RSI(close, n = 14)
  stoch_vals <- stoch(HLC(cbind(high, low, close)))
  atr14 <- ATR(HLC(cbind(high, low, close)), n = 14)[, "atr"]

  daily_ret <- ROC(close, n = 1, type = "discrete") * 100

  df %>%
    mutate(
      SMA_10 = sma10,
      SMA_20 = sma20,
      SMA_50 = sma50,
      EMA_12 = ema12,
      EMA_26 = ema26,
      MACD = if(is.null(dim(macd_list))) NA else macd_list[, 1],
      Signal_Line = if(is.null(dim(macd_list))) NA else macd_list[, 2],
      BB_up = if(is.null(dim(bb))) NA else bb[, "up"],
      BB_dn = if(is.null(dim(bb))) NA else bb[, "dn"],
      RSI = rsi14,
      Stoch_K = stoch_vals[, "fastK"],
      ATR = atr14,
      Daily_Return = daily_ret,
      Cumulative_Return = (Close / first(Close) - 1) * 100,
      Volatility_20 = runSD(Daily_Return, n = 20)
    )
}

portfolio_data <- portfolio_data %>% group_by(Ticker) %>% do(calculate_all_indicators(.)) %>% ungroup()
stock_data <- portfolio_data %>% filter(Ticker == "TECH")

message("✓ Calculated technical indicators")

# -------------------------
# 3. Risk Metrics
# -------------------------
calculate_risk_metrics <- function(returns_pct) {
  r <- na.omit(as.numeric(returns_pct)) / 100
  if (length(r) < 2) return(NULL)
  
  dates <- seq(as.Date("2020-01-01"), by = "day", length.out = length(r))
  r_xts <- xts::xts(r, order.by = dates)
  mdd <- tryCatch(maxDrawdown(r_xts), error = function(e) NA)
  
  list(
    Sharpe = mean(r) / sd(r) * sqrt(252),
    MaxDrawdown = mdd,
    VaR95 = quantile(r, 0.05, na.rm = TRUE) * 100,
    WinRate = sum(r > 0) / length(r) * 100
  )
}

risk_metrics <- calculate_risk_metrics(stock_data$Daily_Return)
message("✓ Calculated risk metrics - Sharpe: ", round(risk_metrics$Sharpe, 2))

# -------------------------
# 4. Backtesting Strategies
# -------------------------
backtest_strategy <- function(df, type = "MA_Crossover") {
  df <- df %>% arrange(Date) %>% mutate(Signal = 0)
  if (type == "MA_Crossover") {
    df <- df %>% mutate(Signal = case_when(
      SMA_20 > SMA_50 & lag(SMA_20) <= lag(SMA_50) ~ 1,
      SMA_20 < SMA_50 & lag(SMA_20) >= lag(SMA_50) ~ -1,
      TRUE ~ 0
    ))
  } else if (type == "RSI") {
    df <- df %>% mutate(Signal = case_when(
      RSI < 30 & lag(RSI) >= 30 ~ 1,
      RSI > 70 & lag(RSI) <= 70 ~ -1,
      TRUE ~ 0
    ))
  }
  df <- df %>% mutate(
    Position = zoo::na.locf(ifelse(Signal != 0, Signal, NA), na.rm = FALSE),
    Position = ifelse(is.na(Position), 0, Position),
    Strategy_Return = Position * lag(Daily_Return),
    Cumulative_Strategy = cumsum(replace_na(Strategy_Return, 0))
  )
  
  trades <- df %>% filter(Signal != 0)
  list(
    data = df,
    metrics = list(
      TotalTrades = nrow(trades),
      WinRate = if(nrow(trades) > 0) sum(trades$Strategy_Return > 0, na.rm = TRUE) / nrow(trades) * 100 else 0,
      TotalReturn = last(df$Cumulative_Strategy)
    )
  )
}

strategies <- c("MA_Crossover", "RSI")
backtest_results <- lapply(strategies, function(s) backtest_strategy(stock_data, s))
names(backtest_results) <- strategies

message("✓ Backtested ", length(strategies), " strategies")

# -------------------------
# 5. Machine Learning Prediction
# -------------------------
ml_df <- stock_data %>% 
  mutate(BB_position = (Close - BB_dn) / pmax(BB_up - BB_dn, 0.01)) %>%
  select(Date, Close, SMA_10, SMA_20, SMA_50, RSI, Volatility_20, Volume) %>% 
  mutate(Target = lead(Close, 5)) %>% 
  na.omit()

# Initialize ML variables
test_rmse <- 0
test_mape <- 0

if (nrow(ml_df) > 30) {
  train_sz <- floor(0.8 * nrow(ml_df))
  train <- ml_df[1:train_sz, ] %>% select(-Date)
  test  <- ml_df[(train_sz + 1):nrow(ml_df), ]
  test_features <- test %>% select(-Date)
  
  rf <- randomForest(Target ~ ., data = train, ntree = 50, importance = TRUE)
  test$Predicted <- predict(rf, test_features)
  test_rmse <- sqrt(mean((test$Target - test$Predicted)^2))
  test_mape <- mean(abs((test$Target - test$Predicted) / test$Target), na.rm = TRUE) * 100
  message("✓ ML model trained - RMSE: ", round(test_rmse, 2), " MAPE: ", round(test_mape, 2), "%")
}

# -------------------------
# 6. ARIMA Forecast
# -------------------------
forecast_30d <- 0
if (nrow(stock_data) > 60) {
  ts_close <- ts(stock_data$Close, frequency = 252)
  arima_fit <- auto.arima(ts_close, seasonal = FALSE, stepwise = TRUE)
  fcast <- forecast(arima_fit, h = 30)
  forecast_30d <- tail(fcast$mean, 1)
  message("✓ ARIMA forecast - 30-day: $", round(forecast_30d, 2))
}

# -------------------------
# 7. Export Results
# -------------------------
out_dir <- getwd()
write.csv(stock_data, file.path(out_dir, "stock_data_complete.csv"), row.names = FALSE)
write.csv(portfolio_data, file.path(out_dir, "portfolio_data_complete.csv"), row.names = FALSE)

# -------------------------
# 8. Generate Professional Visualizations
# -------------------------

# Chart 1: Price with Moving Averages
p1 <- ggplot(stock_data, aes(x = Date)) +
  geom_line(aes(y = Close), color = "#2C3E50", linewidth = 1.2) +
  geom_line(aes(y = SMA_20), color = "#3498DB", linewidth = 0.9, alpha = 0.8) +
  geom_line(aes(y = SMA_50), color = "#E74C3C", linewidth = 0.9, alpha = 0.8) +
  theme_minimal() +
  labs(title = "Price Trends with Moving Averages", subtitle = "Blue: 20-day SMA | Red: 50-day SMA",
       x = "", y = "Price ($)") +
  theme(plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0.5, size = 10, color = "#7f8c8d"),
        panel.grid.minor = element_blank())
ggsave(file.path(out_dir, "price_chart.png"), p1, width = 10, height = 4, dpi = 150)

# Chart 2: RSI Indicator
p2 <- ggplot(stock_data, aes(x = Date, y = RSI)) +
  geom_line(color = "#9B59B6", linewidth = 1) +
  geom_hline(yintercept = 70, linetype = "dashed", color = "#E74C3C", alpha = 0.7) +
  geom_hline(yintercept = 30, linetype = "dashed", color = "#27AE60", alpha = 0.7) +
  geom_ribbon(aes(ymin = 0, ymax = pmin(RSI, 30)), fill = "#27AE60", alpha = 0.2) +
  geom_ribbon(aes(ymin = pmax(RSI, 70), ymax = 100), fill = "#E74C3C", alpha = 0.2) +
  ylim(0, 100) +
  theme_minimal() +
  labs(title = "RSI - Momentum Indicator", subtitle = "Oversold < 30 | Overbought > 70",
       x = "", y = "RSI Value") +
  theme(plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0.5, size = 10, color = "#7f8c8d"),
        panel.grid.minor = element_blank())
ggsave(file.path(out_dir, "rsi_chart.png"), p2, width = 10, height = 3, dpi = 150)

# Chart 3: Strategy Performance Comparison
strategy_df <- data.frame(
  Strategy = c("MA Crossover", "RSI", "Buy & Hold"),
  Return = c(
    backtest_results$MA_Crossover$metrics$TotalReturn,
    backtest_results$RSI$metrics$TotalReturn,
    tail(stock_data$Cumulative_Return, 1)
  )
)
p3 <- ggplot(strategy_df, aes(x = reorder(Strategy, Return), y = Return, fill = Strategy)) +
  geom_bar(stat = "identity", width = 0.6) +
  geom_text(aes(label = sprintf("%.1f%%", Return)), vjust = -0.5, size = 4, fontface = "bold") +
  scale_fill_manual(values = c("#3498DB", "#E74C3C", "#95A5A6")) +
  theme_minimal() +
  labs(title = "Strategy Performance Comparison", subtitle = "Total Returns Over Testing Period",
       x = "", y = "Total Return (%)") +
  theme(plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0.5, size = 10, color = "#7f8c8d"),
        legend.position = "none",
        panel.grid.major.x = element_blank(),
        axis.text.x = element_text(size = 11))
ggsave(file.path(out_dir, "strategy_chart.png"), p3, width = 8, height = 4, dpi = 150)

# Chart 4: Portfolio Performance
portfolio_norm <- portfolio_data %>%
  group_by(Ticker) %>%
  mutate(Normalized = (Close / first(Close) - 1) * 100) %>%
  ungroup()

p4 <- ggplot(portfolio_norm, aes(x = Date, y = Normalized, color = Ticker)) +
  geom_line(linewidth = 1.1) +
  scale_color_manual(values = c("#E74C3C", "#3498DB", "#2ECC71", "#F39C12", "#9B59B6")) +
  theme_minimal() +
  labs(title = "Portfolio Performance - All Stocks", subtitle = "Normalized Returns (Starting at 0%)",
       x = "", y = "Return (%)") +
  theme(plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0.5, size = 10, color = "#7f8c8d"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
ggsave(file.path(out_dir, "portfolio_chart.png"), p4, width = 10, height = 4, dpi = 150)

# Chart 5: Fibonacci Retracement
recent_stock <- tail(stock_data, 60)
fib_high <- max(recent_stock$High, na.rm = TRUE)
fib_low <- min(recent_stock$Low, na.rm = TRUE)
fib_levels <- data.frame(
  Level = c("0% (High)", "23.6%", "38.2%", "50%", "61.8%", "100% (Low)"),
  Price = c(
    fib_high,
    fib_high - 0.236 * (fib_high - fib_low),
    fib_high - 0.382 * (fib_high - fib_low),
    fib_high - 0.500 * (fib_high - fib_low),
    fib_high - 0.618 * (fib_high - fib_low),
    fib_low
  ),
  Color = c("#E74C3C", "#F39C12", "#F1C40F", "#2ECC71", "#3498DB", "#9B59B6")
)

p5 <- ggplot(recent_stock, aes(x = Date, y = Close)) +
  geom_line(color = "#2C3E50", linewidth = 1.2) +
  geom_hline(data = fib_levels, aes(yintercept = Price), 
             linetype = "dashed", color = fib_levels$Color, alpha = 0.6, linewidth = 0.8) +
  annotate("text", x = min(recent_stock$Date), y = fib_levels$Price, 
           label = fib_levels$Level, hjust = 0, vjust = -0.3, size = 3, fontface = "bold") +
  theme_minimal() +
  labs(title = "Fibonacci Retracement Levels", subtitle = "Key Support & Resistance Zones",
       x = "", y = "Price ($)") +
  theme(plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0.5, size = 10, color = "#7f8c8d"))
ggsave(file.path(out_dir, "fibonacci_retracement.png"), p5, width = 10, height = 5, dpi = 150)

message("✓ Generated 5 professional visualizations")

# -------------------------
# 9. Create Professional HTML Dashboard
# -------------------------

# Build HTML using paste instead of sprintf to avoid %% escaping issues
html_head <- '<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Stock Market Analysis Dashboard</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; 
               background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); 
               min-height: 100vh; padding: 20px; }
        .container { max-width: 1200px; margin: 0 auto; background: white; 
                     border-radius: 20px; box-shadow: 0 20px 60px rgba(0,0,0,0.3); overflow: hidden; }
        .header { background: linear-gradient(135deg, #2c3e50 0%, #34495e 100%); 
                  color: white; padding: 40px 30px; text-align: center; }
        .header h1 { font-size: 2.5em; font-weight: 700; margin-bottom: 10px; 
                     text-shadow: 2px 2px 4px rgba(0,0,0,0.3); }
        .header p { font-size: 1.1em; opacity: 0.9; }
        .metrics-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); 
                        gap: 20px; padding: 30px; background: #f8f9fa; }
        .metric-card { background: white; padding: 25px; border-radius: 15px; 
                       box-shadow: 0 4px 15px rgba(0,0,0,0.1); 
                       transition: transform 0.3s ease; border-left: 4px solid; }
        .metric-card:hover { transform: translateY(-5px); box-shadow: 0 8px 25px rgba(0,0,0,0.15); }
        .metric-card.blue { border-color: #3498db; }
        .metric-card.green { border-color: #2ecc71; }
        .metric-card.purple { border-color: #9b59b6; }
        .metric-card.orange { border-color: #e67e22; }
        .metric-label { font-size: 0.85em; color: #7f8c8d; text-transform: uppercase; 
                        letter-spacing: 0.5px; margin-bottom: 8px; }
        .metric-value { font-size: 2em; font-weight: 700; color: #2c3e50; }
        .metric-value.positive { color: #27ae60; }
        .metric-value.negative { color: #e74c3c; }
        .section { padding: 40px 30px; }
        .section:nth-child(even) { background: #f8f9fa; }
        .section-title { font-size: 1.8em; font-weight: 700; color: #2c3e50; 
                         margin-bottom: 25px; padding-bottom: 15px; 
                         border-bottom: 3px solid #3498db; display: inline-block; }
        .chart-container { background: white; padding: 20px; border-radius: 15px; 
                           box-shadow: 0 4px 15px rgba(0,0,0,0.1); margin-bottom: 30px; }
        .chart-container img { width: 100%; height: auto; border-radius: 10px; }
        table { width: 100%; border-collapse: collapse; background: white; 
                border-radius: 15px; overflow: hidden; box-shadow: 0 4px 15px rgba(0,0,0,0.1); }
        th { background: linear-gradient(135deg, #3498db 0%, #2980b9 100%); 
             color: white; padding: 15px; text-align: left; font-weight: 600; 
             text-transform: uppercase; font-size: 0.85em; }
        td { padding: 15px; border-bottom: 1px solid #ecf0f1; color: #2c3e50; }
        tr:hover { background: #f8f9fa; }
        .badge { display: inline-block; padding: 5px 12px; border-radius: 20px; 
                 font-size: 0.85em; font-weight: 600; }
        .badge.success { background: #d5f4e6; color: #27ae60; }
        .badge.warning { background: #fdeaea; color: #e74c3c; }
        .footer { background: #2c3e50; color: white; text-align: center; 
                  padding: 20px; font-size: 0.9em; }
        @media (max-width: 768px) { 
            .metrics-grid { grid-template-columns: 1fr; }
            .header h1 { font-size: 1.8em; }
        }
    </style>
</head>
<body>
    <div class="container">'

html_header <- paste0('
        <div class="header">
            <h1>📊 Stock Market Analysis Dashboard</h1>
            <p>Comprehensive Technical Analysis & Trading Strategies • ', format(Sys.Date(), "%B %d, %Y"), '</p>
        </div>')

html_metrics <- paste0('
        <div class="metrics-grid">
            <div class="metric-card blue">
                <div class="metric-label">Sharpe Ratio</div>
                <div class="metric-value">', round(risk_metrics$Sharpe, 2), '</div>
            </div>
            <div class="metric-card green">
                <div class="metric-label">Win Rate</div>
                <div class="metric-value">', round(risk_metrics$WinRate, 1), '%</div>
            </div>
            <div class="metric-card purple">
                <div class="metric-label">ML Accuracy</div>
                <div class="metric-value">', round(100 - test_mape, 1), '%</div>
            </div>
            <div class="metric-card orange">
                <div class="metric-label">Max Drawdown</div>
                <div class="metric-value negative">', round(risk_metrics$MaxDrawdown * 100, 1), '%</div>
            </div>
        </div>')

html_charts <- '
        <div class="section">
            <h2 class="section-title">Price Analysis & Trends</h2>
            <div class="chart-container">
                <img src="price_chart.png" alt="Price Chart with Moving Averages">
            </div>
            <div class="chart-container">
                <img src="fibonacci_retracement.png" alt="Fibonacci Retracement Levels">
            </div>
        </div>
        
        <div class="section">
            <h2 class="section-title">Technical Indicators</h2>
            <div class="chart-container">
                <img src="rsi_chart.png" alt="RSI Momentum Indicator">
            </div>
        </div>
        
        <div class="section">
            <h2 class="section-title">Trading Strategy Performance</h2>
            <div class="chart-container">
                <img src="strategy_chart.png" alt="Strategy Comparison">
            </div>'

ma_ret <- backtest_results$MA_Crossover$metrics$TotalReturn
rsi_ret <- backtest_results$RSI$metrics$TotalReturn
bh_ret <- tail(stock_data$Cumulative_Return, 1)

html_table <- paste0('
            <table>
                <thead>
                    <tr>
                        <th>Strategy</th>
                        <th>Total Trades</th>
                        <th>Win Rate</th>
                        <th>Total Return</th>
                        <th>Status</th>
                    </tr>
                </thead>
                <tbody>
                    <tr>
                        <td><strong>MA Crossover</strong></td>
                        <td>', backtest_results$MA_Crossover$metrics$TotalTrades, '</td>
                        <td>', round(backtest_results$MA_Crossover$metrics$WinRate, 1), '%</td>
                        <td class="', ifelse(ma_ret > 0, 'positive', 'negative'), '"><strong>', round(ma_ret, 2), '%</strong></td>
                        <td><span class="badge ', ifelse(ma_ret > 0, 'success', 'warning'), '">', ifelse(ma_ret > 0, 'Profitable', 'Loss'), '</span></td>
                    </tr>
                    <tr>
                        <td><strong>RSI Strategy</strong></td>
                        <td>', backtest_results$RSI$metrics$TotalTrades, '</td>
                        <td>', round(backtest_results$RSI$metrics$WinRate, 1), '%</td>
                        <td class="', ifelse(rsi_ret > 0, 'positive', 'negative'), '"><strong>', round(rsi_ret, 2), '%</strong></td>
                        <td><span class="badge ', ifelse(rsi_ret > 0, 'success', 'warning'), '">', ifelse(rsi_ret > 0, 'Profitable', 'Loss'), '</span></td>
                    </tr>
                    <tr>
                        <td><strong>Buy & Hold</strong></td>
                        <td>-</td>
                        <td>', round(risk_metrics$WinRate, 1), '%</td>
                        <td class="', ifelse(bh_ret > 0, 'positive', 'negative'), '"><strong>', round(bh_ret, 2), '%</strong></td>
                        <td><span class="badge success">Baseline</span></td>
                    </tr>
                </tbody>
            </table>
        </div>')

html_portfolio <- '
        <div class="section">
            <h2 class="section-title">Portfolio Overview</h2>
            <div class="chart-container">
                <img src="portfolio_chart.png" alt="Portfolio Performance">
            </div>
        </div>'

html_ml <- paste0('
        <div class="section">
            <h2 class="section-title">Machine Learning Insights</h2>
            <div class="metrics-grid">
                <div class="metric-card blue">
                    <div class="metric-label">Model Type</div>
                    <div class="metric-value" style="font-size: 1.2em;">Random Forest</div>
                </div>
                <div class="metric-card green">
                    <div class="metric-label">RMSE</div>
                    <div class="metric-value">', round(test_rmse, 2), '</div>
                </div>
                <div class="metric-card purple">
                    <div class="metric-label">MAPE</div>
                    <div class="metric-value">', round(test_mape, 2), '%</div>
                </div>
                <div class="metric-card orange">
                    <div class="metric-label">Forecast (30d)</div>
                    <div class="metric-value" style="font-size: 1.3em;">$', round(forecast_30d, 2), '</div>
                </div>
            </div>
        </div>')

html_footer <- paste0('
        <div class="footer">
            Generated by Advanced Stock Market Analysis System • ', R.version.string, '
        </div>
    </div>
</body>
</html>')

html_report <- paste0(html_head, html_header, html_metrics, html_charts, html_table, html_portfolio, html_ml, html_footer)

writeLines(html_report, file.path(out_dir, "analysis_report.html"))

message("\n================================")
message("✓✓✓ ANALYSIS COMPLETE! ✓✓✓")
message("================================")
message("Output files saved to: ", getwd())
message("- stock_data_complete.csv")
message("- portfolio_data_complete.csv")
message("- 5 professional PNG charts")
message("- analysis_report.html (INTERACTIVE DASHBOARD)")
message("\n🌐 Open analysis_report.html in your browser to view the dashboard!")
