# ===========================================================================
# STEP 1: Install Required Packages
# Run this ONCE before running the main analysis
# ===========================================================================

cat("Installing R packages for Stock Market Analysis...\n\n")

# Setup user library (no admin required)
user_lib <- Sys.getenv("R_LIBS_USER")
dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(user_lib, .libPaths()))

cat("Installing to:", user_lib, "\n\n")
cat("This will take 5-15 minutes depending on your internet speed.\n")
cat("You'll see compilation messages - this is normal!\n\n")

# List of required packages
packages <- c(
  "ggplot2", "dplyr", "tidyr", "lubridate", "zoo", "scales",
  "gridExtra", "corrplot", "plotly", "quantmod", "PerformanceAnalytics",
  "TTR", "forecast", "tseries", "randomForest", "caret", "reshape2"
)

# Install one by one with progress
total <- length(packages)
for (i in seq_along(packages)) {
  pkg <- packages[i]
  cat(sprintf("[%d/%d] Installing %s...\n", i, total, pkg))
  
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    tryCatch({
      install.packages(pkg, repos = "https://cloud.r-project.org", lib = user_lib, quiet = FALSE)
      cat(sprintf("  ✓ %s installed successfully\n\n", pkg))
    }, error = function(e) {
      cat(sprintf("  ✗ Failed to install %s: %s\n\n", pkg, e$message))
    })
  } else {
    cat(sprintf("  ✓ %s already installed\n\n", pkg))
  }
}

cat("\n")
cat("==================================================\n")
cat("Installation complete!\n")
cat("Now you can run: analysis.r\n")
cat("==================================================\n")
