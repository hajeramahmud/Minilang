const express = require('express');
const cors = require('cors');

const compileRoutes = require('./routes/compileRoutes');

const app = express();
const PORT = process.env.PORT || 5000;

// Middleware
app.use(cors());
app.use(express.json({ limit: '1mb' }));

// Home route
app.get('/', (req, res) => {
    res.json({
        message: 'MiniLang Compiler Backend is running!'
    });
});

// Health check
app.get('/api/health', (req, res) => {
    res.status(200).json({
        success: true,
        message: 'Backend is healthy',
        status: 'running'
    });
});

// Compile API
app.use('/api', compileRoutes);

// Unknown route
app.use((req, res) => {
    res.status(404).json({
        success: false,
        message: 'API route not found'
    });
});

// Error handler
app.use((err, req, res, next) => {
    console.error('Server Error:', err.message);

    res.status(500).json({
        success: false,
        message: 'Internal server error'
    });
});

// Start server
app.listen(PORT, () => {
    console.log(`MiniLang Backend running at http://localhost:${PORT}`);
});
