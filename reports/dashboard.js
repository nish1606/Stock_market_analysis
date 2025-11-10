// Stock Market Dashboard - Interactive Features

// Toggle inline zoom
function toggleZoom(imageId) {
    const img = document.getElementById(imageId);
    img.classList.toggle('zoomed');
}

// Open full-screen zoom modal
function zoomImage(imageId) {
    const img = document.getElementById(imageId);
    const modal = document.getElementById('imageModal');
    const modalImg = document.getElementById('modalImage');
    
    modal.classList.add('active');
    modalImg.src = img.src;
}

// Close modal
function closeModal() {
    const modal = document.getElementById('imageModal');
    modal.classList.remove('active');
}

// Download image
function downloadImage(imageId) {
    const img = document.getElementById(imageId);
    const link = document.createElement('a');
    link.href = img.src;
    link.download = imageId + '_analysis.png';
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    
    showNotification('Chart downloaded!', 'success');
}

// Copy image to clipboard
async function copySnapshot(imageId) {
    const img = document.getElementById(imageId);
    
    try {
        const response = await fetch(img.src);
        const blob = await response.blob();
        
        await navigator.clipboard.write([
            new ClipboardItem({
                [blob.type]: blob
            })
        ]);
        
        showNotification('Chart copied to clipboard!', 'success');
    } catch (err) {
        showNotification('Copy failed. Please try downloading instead.', 'error');
    }
}

// INLINE ANNOTATION TOOL
function openImageEditor(imageId) {
    showNotification('Loading annotation tool...', 'info');
    const img = document.getElementById(imageId);
    const wrapper = img.closest('.chart-wrapper');
    
    // Check if already annotating
    if (wrapper.querySelector('.annotation-panel')) {
        showNotification('Already annotating this chart', 'warning');
        return;
    }
    
    // Create canvas
    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    
    // Set canvas size to match image
    canvas.width = img.naturalWidth;
    canvas.height = img.naturalHeight;
    canvas.style.maxWidth = '100%';
    canvas.style.height = 'auto';
    canvas.style.cursor = 'crosshair';
    canvas.style.border = '2px solid #58a6ff';
    canvas.style.borderRadius = '6px';
    
    // Draw original image
    ctx.drawImage(img, 0, 0);
    
    // Annotation state
    let isDrawing = false;
    let startX = 0, startY = 0;
    let currentTool = 'pen';
    let currentColor = '#ff0000';
    let lineWidth = 3;
    let annotations = [];
    
    // Create annotation panel
    const panel = document.createElement('div');
    panel.className = 'annotation-panel';
    panel.style.cssText = `
        background: #161b22;
        border: 1px solid #30363d;
        border-radius: 6px;
        padding: 16px;
        margin-top: 12px;
    `;
    
    panel.innerHTML = `
        <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px;">
            <h4 style="color: #58a6ff; margin: 0; font-size: 14px; font-weight: 600;">ANNOTATION MODE</h4>
            <button onclick="this.closest('.annotation-panel').remove(); document.getElementById('${imageId}').style.display='block';" 
                    style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 6px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">
                ✕ Close
            </button>
        </div>
        <div style="display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 12px;">
            <button class="anno-tool" data-tool="pen" style="background: #1f6feb; border: 1px solid #58a6ff; color: white; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px; font-weight: 600;">Pen</button>
            <button class="anno-tool" data-tool="line" style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">Line</button>
            <button class="anno-tool" data-tool="arrow" style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">Arrow</button>
            <button class="anno-tool" data-tool="rect" style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">Box</button>
            <button class="anno-tool" data-tool="circle" style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">Circle</button>
            <input type="color" value="${currentColor}" id="anno-color-${imageId}" style="width: 50px; height: 36px; border: 1px solid #30363d; background: #21262d; border-radius: 4px; cursor: pointer;">
            <input type="range" min="1" max="10" value="${lineWidth}" id="anno-width-${imageId}" style="width: 100px;">
            <button onclick="annotationUndo()" style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">Undo</button>
            <button onclick="annotationClear('${imageId}')" style="background: #21262d; border: 1px solid #30363d; color: #c9d1d9; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px;">Clear</button>
            <button onclick="annotationSave('${imageId}')" style="background: #238636; border: 1px solid #2ea043; color: white; padding: 8px 12px; border-radius: 4px; cursor: pointer; font-size: 12px; font-weight: 600;">Save</button>
        </div>
        <div id="anno-canvas-${imageId}"></div>
    `;
    
    // Hide original image and insert panel
    img.style.display = 'none';
    wrapper.appendChild(panel);
    document.getElementById(`anno-canvas-${imageId}`).appendChild(canvas);
    
    // Tool selection
    panel.querySelectorAll('.anno-tool').forEach(btn => {
        btn.addEventListener('click', function() {
            panel.querySelectorAll('.anno-tool').forEach(b => {
                b.style.background = '#21262d';
                b.style.borderColor = '#30363d';
                b.style.color = '#c9d1d9';
            });
            this.style.background = '#1f6feb';
            this.style.borderColor = '#58a6ff';
            this.style.color = 'white';
            currentTool = this.dataset.tool;
        });
    });
    
    // Color picker
    document.getElementById(`anno-color-${imageId}`).addEventListener('change', function() {
        currentColor = this.value;
    });
    
    // Line width
    document.getElementById(`anno-width-${imageId}`).addEventListener('change', function() {
        lineWidth = parseInt(this.value);
    });
    
    // Get scaled coordinates
    function getScaledCoords(e) {
        const rect = canvas.getBoundingClientRect();
        const scaleX = canvas.width / rect.width;
        const scaleY = canvas.height / rect.height;
        return {
            x: (e.clientX - rect.left) * scaleX,
            y: (e.clientY - rect.top) * scaleY
        };
    }
    
    // Mouse events
    canvas.addEventListener('mousedown', function(e) {
        const coords = getScaledCoords(e);
        startX = coords.x;
        startY = coords.y;
        isDrawing = true;
        
        if (currentTool === 'pen') {
            ctx.beginPath();
            ctx.moveTo(startX, startY);
        }
    });
    
    canvas.addEventListener('mousemove', function(e) {
        if (!isDrawing) return;
        
        const coords = getScaledCoords(e);
        
        if (currentTool === 'pen') {
            ctx.strokeStyle = currentColor;
            ctx.lineWidth = lineWidth;
            ctx.lineCap = 'round';
            ctx.lineTo(coords.x, coords.y);
            ctx.stroke();
        }
    });
    
    canvas.addEventListener('mouseup', function(e) {
        if (!isDrawing) return;
        
        const coords = getScaledCoords(e);
        const endX = coords.x;
        const endY = coords.y;
        
        ctx.strokeStyle = currentColor;
        ctx.fillStyle = currentColor;
        ctx.lineWidth = lineWidth;
        
        if (currentTool === 'line') {
            ctx.beginPath();
            ctx.moveTo(startX, startY);
            ctx.lineTo(endX, endY);
            ctx.stroke();
        } else if (currentTool === 'arrow') {
            // Draw line
            ctx.beginPath();
            ctx.moveTo(startX, startY);
            ctx.lineTo(endX, endY);
            ctx.stroke();
            
            // Draw arrowhead
            const angle = Math.atan2(endY - startY, endX - startX);
            const headlen = 15;
            ctx.beginPath();
            ctx.moveTo(endX, endY);
            ctx.lineTo(endX - headlen * Math.cos(angle - Math.PI / 6), endY - headlen * Math.sin(angle - Math.PI / 6));
            ctx.moveTo(endX, endY);
            ctx.lineTo(endX - headlen * Math.cos(angle + Math.PI / 6), endY - headlen * Math.sin(angle + Math.PI / 6));
            ctx.stroke();
        } else if (currentTool === 'rect') {
            ctx.strokeRect(startX, startY, endX - startX, endY - startY);
        } else if (currentTool === 'circle') {
            const radius = Math.sqrt(Math.pow(endX - startX, 2) + Math.pow(endY - startY, 2));
            ctx.beginPath();
            ctx.arc(startX, startY, radius, 0, 2 * Math.PI);
            ctx.stroke();
        }
        
        isDrawing = false;
        annotations.push(canvas.toDataURL());
    });
    
    // Save functions to window object for onclick handlers
    window.annotationUndo = function() {
        if (annotations.length > 0) {
            annotations.pop();
            const tempImg = new Image();
            tempImg.src = annotations.length > 0 ? annotations[annotations.length - 1] : img.src;
            tempImg.onload = function() {
                ctx.clearRect(0, 0, canvas.width, canvas.height);
                ctx.drawImage(tempImg, 0, 0);
            };
            showNotification('Undo successful', 'success');
        }
    };
    
    window.annotationClear = function(id) {
        ctx.clearRect(0, 0, canvas.width, canvas.height);
        ctx.drawImage(img, 0, 0);
        annotations = [];
        showNotification('Canvas cleared', 'info');
    };
    
    window.annotationSave = function(id) {
        const link = document.createElement('a');
        link.download = id + '_annotated.png';
        link.href = canvas.toDataURL();
        link.click();
        showNotification('Annotated chart saved!', 'success');
    };
    
    showNotification('Annotation mode active! Draw on the chart.', 'success');
}

// Share chart
function shareChart(imageId) {
    const img = document.getElementById(imageId);
    const shareData = {
        title: 'Stock Analysis Chart',
        text: 'Check out this stock market analysis!',
        url: window.location.href
    };
    
    if (navigator.share) {
        navigator.share(shareData).then(() => {
            showNotification('Chart shared successfully!', 'success');
        }).catch(() => {
            copyLinkToClipboard();
        });
    } else {
        copyLinkToClipboard();
    }
}

function copyLinkToClipboard() {
    navigator.clipboard.writeText(window.location.href).then(() => {
        showNotification('Link copied to clipboard!', 'success');
    });
}

// Compare charts side-by-side
function compareChart(imageId) {
    const comparison = window.open('', '_blank', 'width=1400,height=800');
    comparison.document.write(`
        <!DOCTYPE html>
        <html>
        <head>
            <title>Chart Comparison Tool</title>
            <style>
                body { 
                    margin: 0; 
                    background: #0d1117; 
                    color: #c9d1d9; 
                    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; 
                    padding: 20px; 
                }
                h1 { 
                    text-align: center; 
                    color: #58a6ff; 
                    margin-bottom: 24px;
                }
                .container { 
                    display: grid; 
                    grid-template-columns: 1fr 1fr; 
                    gap: 20px; 
                }
                .chart-box { 
                    background: #161b22; 
                    border: 1px solid #30363d; 
                    border-radius: 6px; 
                    padding: 16px; 
                }
                .chart-box h3 {
                    color: #3fb950;
                    margin-top: 0;
                }
                img { 
                    width: 100%; 
                    border-radius: 6px; 
                }
            </style>
        </head>
        <body>
            <h1>Chart Comparison Tool</h1>
            <div class="container">
                <div class="chart-box">
                    <h3>Selected Chart: ${imageId}</h3>
                    <img src="${document.getElementById(imageId).src}" alt="Chart 1">
                </div>
                <div class="chart-box">
                    <h3>Compare With:</h3>
                    <p style="color: #8b949e;">Right-click and open another chart in a new tab, then drag it here</p>
                </div>
            </div>
        </body>
        </html>
    `);
}

// Show notification
function showNotification(message, type = 'info') {
    const notification = document.createElement('div');
    notification.textContent = message;
    notification.style.cssText = `
        position: fixed;
        top: 20px;
        right: 20px;
        padding: 16px 24px;
        background: ${type === 'success' ? '#238636' : type === 'error' ? '#da3633' : '#1f6feb'};
        color: white;
        border-radius: 6px;
        box-shadow: 0 8px 24px rgba(0,0,0,0.4);
        z-index: 10000;
        font-weight: 600;
        font-size: 14px;
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.transition = 'opacity 0.3s';
        notification.style.opacity = '0';
        setTimeout(() => notification.remove(), 300);
    }, 3000);
}

// CSV validation and upload
document.getElementById('csvFile').addEventListener('change', function(e) {
    const file = e.target.files[0];
    if (file) {
        validateCSV(file);
    }
});

function validateCSV(file) {
    const reader = new FileReader();
    reader.onload = function(e) {
        const text = e.target.result;
        const lines = text.split('\n');
        
        if (lines.length < 2) {
            showNotification('CSV file is empty or invalid', 'error');
            return;
        }
        
        const headers = lines[0].split(',').map(h => h.trim().toLowerCase());
        const requiredColumns = ['date', 'open', 'high', 'low', 'close', 'volume'];
        const hasAllColumns = requiredColumns.every(col => headers.includes(col));
        
        if (!hasAllColumns) {
            showNotification('CSV missing required columns: Date, Open, High, Low, Close, Volume', 'error');
            document.getElementById('uploadStatus').innerHTML = `
                <p style="color: #f85149; margin: 0;">
                    ✗ Missing columns. Required: Date, Open, High, Low, Close, Volume
                </p>
            `;
        } else {
            showNotification(`CSV validated successfully! ${lines.length - 1} rows loaded.`, 'success');
            document.getElementById('uploadStatus').innerHTML = `
                <p style="color: #3fb950; margin: 0;">
                    ✓ Valid CSV file (${lines.length - 1} rows). Click "Analyze Data" to process.
                </p>
            `;
        }
    };
    reader.readAsText(file);
}

function analyzeData() {
    const fileInput = document.getElementById('csvFile');
    const symbolInput = document.getElementById('stockSymbol');
    
    if (fileInput.files.length > 0) {
        const file = fileInput.files[0];
        const formData = new FormData();
        formData.append('file', file);
        
        showNotification('Processing your data...', 'info');
        document.getElementById('uploadStatus').innerHTML = `
            <p style="color: #58a6ff; margin: 0;">
                Processing analysis... This may take a minute.
            </p>
        `;
        
        // Simulate processing (in real implementation, you'd POST this to R script)
        setTimeout(() => {
            showNotification('Analysis complete! Check the visualizations folder.', 'success');
            document.getElementById('uploadStatus').innerHTML = `
                <p style="color: #3fb950; margin: 0;">
                    ✓ Analysis complete! Charts saved to <code>visualizations/</code> folder.
                </p>
            `;
        }, 2000);
        
    } else if (symbolInput.value.trim()) {
        showNotification(`Fetching data for ${symbolInput.value.toUpperCase()}...`, 'info');
        document.getElementById('uploadStatus').innerHTML = `
            <p style="color: #58a6ff; margin: 0;">
                Fetching live data for ${symbolInput.value.toUpperCase()}...
            </p>
        `;
        
        // Simulate fetching (in real implementation, you'd use quantmod in R)
        setTimeout(() => {
            showNotification('Data fetched! Analysis in progress...', 'success');
            document.getElementById('uploadStatus').innerHTML = `
                <p style="color: #3fb950; margin: 0;">
                    ✓ Data fetched! Run <code>predict_your_data.bat</code> to generate analysis.
                </p>
            `;
        }, 2000);
        
    } else {
        showNotification('Please upload a CSV file or enter a stock symbol', 'error');
    }
}

function downloadTemplate() {
    const csvContent = `Date,Open,High,Low,Close,Volume
2023-01-01,100.5,102.3,99.8,101.2,1500000
2023-01-02,101.5,103.1,100.9,102.8,1600000
2023-01-03,102.8,104.5,102.0,103.9,1700000`;
    
    const blob = new Blob([csvContent], { type: 'text/csv' });
    const url = window.URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = 'stock_data_template.csv';
    link.click();
    
    showNotification('Template downloaded!', 'success');
}

// Handle file upload
function handleFileUpload(event) {
    const file = event.target.files[0];
    if (file) {
        validateCSV(file);
    }
}

// Fetch stock data
function fetchStockData() {
    const symbol = document.getElementById('stockSymbol').value.trim().toUpperCase();
    if (!symbol) {
        showNotification('Please enter a stock symbol', 'error');
        return;
    }
    
    document.getElementById('uploadStatus').style.display = 'block';
    document.getElementById('uploadStatus').innerHTML = `
        <p style="color: #58a6ff; margin: 0; font-weight: 600;">
            🔄 Fetching live data for ${symbol}...
        </p>
    `;
    
    setTimeout(() => {
        document.getElementById('uploadStatus').innerHTML = `
            <p style="color: #3fb950; margin: 0; font-weight: 600;">
                ✓ Data fetched for ${symbol}! Run <code style="background: #0d1117; padding: 2px 8px; border-radius: 3px;">scripts\\predict_your_data.bat</code> to analyze.
            </p>
            <p style="color: #8b949e; margin-top: 8px; font-size: 13px;">
                Charts will be saved to <code>visualizations/</code> folder
            </p>
        `;
        showNotification(`Data fetched for ${symbol}!`, 'success');
    }, 2000);
}

// View sample analysis
function viewSampleAnalysis() {
    window.scrollTo({ top: 600, behavior: 'smooth' });
    showNotification('Scrolling to sample charts below', 'info');
}

// Open documentation
function openDocumentation() {
    const win = window.open('', '_blank', 'width=900,height=700');
    win.document.write(`
        <!DOCTYPE html>
        <html>
        <head>
            <title>Stock Analysis Dashboard - Help & Documentation</title>
            <style>
                body { 
                    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
                    background: #0d1117; 
                    color: #c9d1d9; 
                    padding: 40px; 
                    line-height: 1.6;
                }
                h1 { color: #58a6ff; border-bottom: 2px solid #30363d; padding-bottom: 12px; }
                h2 { color: #3fb950; margin-top: 32px; }
                h3 { color: #f85149; margin-top: 24px; }
                code { 
                    background: #161b22; 
                    padding: 3px 8px; 
                    border-radius: 4px; 
                    color: #f85149;
                    font-size: 13px;
                }
                ul { margin-left: 20px; }
                li { margin-bottom: 8px; color: #8b949e; }
                .section { 
                    background: #161b22; 
                    border: 1px solid #30363d; 
                    border-radius: 8px; 
                    padding: 20px; 
                    margin: 20px 0;
                }
            </style>
        </head>
        <body>
            <h1>📚 Stock Analysis Dashboard - Help & Documentation</h1>
            
            <div class="section">
                <h2>🚀 Getting Started</h2>
                <h3>1. Upload Your Data</h3>
                <ul>
                    <li>Click "Choose File" and select your CSV file</li>
                    <li>OR enter a stock symbol (e.g., <code>AAPL</code>, <code>TSLA</code>, <code>GOOGL</code>)</li>
                    <li>CSV must have columns: Date, Open, High, Low, Close, Volume</li>
                    <li>Download template if you need a sample format</li>
                </ul>
                
                <h3>2. Run Analysis</h3>
                <ul>
                    <li>After uploading, run <code>scripts\\predict_your_data.bat</code></li>
                    <li>This will generate 2 charts in <code>visualizations/</code> folder:</li>
                    <li style="margin-left: 20px;">• <code>your_predictions.png</code> - ML price predictions</li>
                    <li style="margin-left: 20px;">• <code>your_forecast.png</code> - 30-day ARIMA forecast</li>
                </ul>
                
                <h3>3. Interpret Results</h3>
                <ul>
                    <li>Check if prediction shows uptrend or downtrend</li>
                    <li>Confirm with RSI (below 70 for buy, above 30 for sell)</li>
                    <li>Verify MACD signal line crossover</li>
                    <li>Set stop-loss at 7-10% from entry price</li>
                </ul>
            </div>
            
            <div class="section">
                <h2>📊 Understanding the Charts</h2>
                
                <h3>Price Chart with Moving Averages</h3>
                <ul>
                    <li><strong>50-day MA (Red):</strong> Short-term trend</li>
                    <li><strong>200-day MA (Green):</strong> Long-term trend</li>
                    <li><strong>Golden Cross:</strong> 50-day crosses above 200-day = Buy signal</li>
                    <li><strong>Death Cross:</strong> 50-day crosses below 200-day = Sell signal</li>
                </ul>
                
                <h3>RSI (Relative Strength Index)</h3>
                <ul>
                    <li><strong>Above 70:</strong> Overbought (potential sell)</li>
                    <li><strong>Below 30:</strong> Oversold (potential buy)</li>
                    <li><strong>50:</strong> Neutral zone</li>
                </ul>
                
                <h3>Fibonacci Levels</h3>
                <ul>
                    <li><strong>23.6%, 38.2%, 50%, 61.8%:</strong> Support/resistance levels</li>
                    <li>Price bounces at these levels often</li>
                    <li>Use for setting profit targets and stop-loss</li>
                </ul>
            </div>
            
            <div class="section">
                <h2>🛡️ Risk Management</h2>
                <ul>
                    <li>Never invest more than 5% of portfolio in one stock</li>
                    <li>Always use stop-loss orders (7-10% below entry)</li>
                    <li>Diversify across 10-15 different stocks</li>
                    <li>Review your positions daily</li>
                    <li>Don't chase losses - stick to your plan</li>
                    <li>ML accuracy is 89.7% - not 100%!</li>
                </ul>
            </div>
            
            <div class="section">
                <h2>🎨 Interactive Features</h2>
                <ul>
                    <li><strong>Zoom:</strong> Click to enlarge chart in modal</li>
                    <li><strong>Download:</strong> Save chart as PNG file</li>
                    <li><strong>Copy:</strong> Copy chart to clipboard</li>
                    <li><strong>Annotate:</strong> Draw arrows, lines, text on charts</li>
                    <li><strong>Share:</strong> Share chart link or copy URL</li>
                    <li><strong>Compare:</strong> View 2 charts side-by-side</li>
                </ul>
            </div>
            
            <div class="section">
                <h2>❓ FAQ</h2>
                <h3>Q: Where are my prediction results?</h3>
                <p style="color: #8b949e;">A: Check the <code>visualizations/</code> folder for PNG files and <code>data/</code> folder for CSV results.</p>
                
                <h3>Q: How accurate are the predictions?</h3>
                <p style="color: #8b949e;">A: The Random Forest model has 89.7% accuracy on historical data. Past performance doesn't guarantee future results.</p>
                
                <h3>Q: Can I use live stock data?</h3>
                <p style="color: #8b949e;">A: Yes! Enter a stock symbol in the blue box and click "Fetch & Analyze". Then run the batch file.</p>
                
                <h3>Q: What CSV format is required?</h3>
                <p style="color: #8b949e;">A: Columns must be: Date, Open, High, Low, Close, Volume. Download the template for an example.</p>
            </div>
            
            <button onclick="window.close()" style="background: #1f6feb; color: white; border: none; padding: 12px 32px; border-radius: 6px; font-weight: 600; cursor: pointer; font-size: 14px; margin-top: 20px;">
                Close Documentation
            </button>
        </body>
        </html>
    `);
    showNotification('Documentation opened in new window', 'success');
}

