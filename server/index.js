const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, '../public')));

const uploadsDir = path.join(__dirname, '../uploads');
if (!fs.existsSync(uploadsDir)) {
    fs.mkdirSync(uploadsDir, { recursive: true });
}

const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, uploadsDir);
    },
    filename: (req, file, cb) => {
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        cb(null, uniqueSuffix + path.extname(file.originalname));
    }
});

const fileFilter = (req, file, cb) => {
    const allowedTypes = /jpeg|jpg|png|gif|webp/;
    const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mimetype = allowedTypes.test(file.mimetype);

    if (mimetype && extname) {
        return cb(null, true);
    } else {
        cb(new Error('Only images are allowed (jpeg, jpg, png, gif, webp)'));
    }
};

const upload = multer({
    storage: storage,
    limits: { fileSize: 5 * 1024 * 1024 },
    fileFilter: fileFilter
});

app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, '../public/index.html'));
});

app.post('/upload', upload.single('image'), (req, res) => {
    if (!req.file) {
        return res.status(400).json({ error: 'No file uploaded' });
    }

    console.log(`New image uploaded: ${req.file.filename}`);
    res.json({
        success: true,
        filename: req.file.filename,
        size: req.file.size
    });
});

app.get('/images', (req, res) => {
    fs.readdir(uploadsDir, (err, files) => {
        if (err) {
            return res.status(500).json({ error: 'Unable to read images directory' });
        }

        const imageFiles = files
            .filter(file => /\.(jpg|jpeg|png|gif|webp)$/i.test(file))
            .map(file => {
                const filePath = path.join(uploadsDir, file);
                const stats = fs.statSync(filePath);
                return {
                    filename: file,
                    uploadTime: stats.birthtime,
                    size: stats.size
                };
            })
            .sort((a, b) => a.uploadTime - b.uploadTime);

        res.json(imageFiles);
    });
});

app.get('/images/:filename', (req, res) => {
    const filePath = path.join(uploadsDir, req.params.filename);

    if (fs.existsSync(filePath)) {
        res.sendFile(filePath);
    } else {
        res.status(404).json({ error: 'Image not found' });
    }
});

app.delete('/images/:filename', (req, res) => {
    const filePath = path.join(uploadsDir, req.params.filename);

    if (fs.existsSync(filePath)) {
        fs.unlink(filePath, (err) => {
            if (err) {
                return res.status(500).json({ error: 'Failed to delete image' });
            }
            console.log(`Image deleted: ${req.params.filename}`);
            res.json({ success: true, message: 'Image deleted successfully' });
        });
    } else {
        res.status(404).json({ error: 'Image not found' });
    }
});

app.get('/status', (req, res) => {
    fs.readdir(uploadsDir, (err, files) => {
        if (err) {
            return res.status(500).json({ error: 'Unable to read status' });
        }

        const imageCount = files.filter(file => /\.(jpg|jpeg|png|gif|webp)$/i.test(file)).length;
        res.json({
            status: 'running',
            imageCount: imageCount,
            uploadDir: uploadsDir
        });
    });
});

app.use((error, req, res, next) => {
    if (error instanceof multer.MulterError) {
        if (error.code === 'LIMIT_FILE_SIZE') {
            return res.status(400).json({ error: 'File too large. Max size is 5MB' });
        }
    }
    res.status(500).json({ error: error.message });
});

app.listen(PORT, '0.0.0.0', () => {
    console.log(`PixelPot server running on http://0.0.0.0:${PORT}`);
    console.log(`Images will be stored in: ${uploadsDir}`);
});