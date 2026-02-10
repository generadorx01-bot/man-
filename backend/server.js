const express = require('express');
const { Pool } = require('pg'); // PostgreSQL Driver
const cors = require('cors');
const bodyParser = require('body-parser');
const fs = require('fs');
const path = require('path');
const multer = require('multer');

const app = express();
const PORT = 3001; // Changed to avoid conflict with User's other project

// --- MULTER CONFIGURATION FOR IMAGE UPLOADS ---
const COVERS_DIR = path.join(__dirname, 'public', 'covers');
const FLYERS_DIR = path.join(__dirname, 'public', 'flyers');
const VIDEOS_DIR = path.join(__dirname, 'public', 'videos');

// Ensure directories exist
[COVERS_DIR, FLYERS_DIR, VIDEOS_DIR].forEach(dir => {
    if (!fs.existsSync(dir)) {
        fs.mkdirSync(dir, { recursive: true });
    }
});

const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, COVERS_DIR);
    },
    filename: (req, file, cb) => {
        // Generate unique filename: timestamp_originalname
        const uniqueName = `${Date.now()}_${file.originalname.replace(/\s+/g, '_')}`;
        cb(null, uniqueName);
    }
});

const fileFilter = (req, file, cb) => {
    // Accept only jpg, jpeg, png
    const allowedTypes = ['image/jpeg', 'image/jpg', 'image/png'];
    if (allowedTypes.includes(file.mimetype)) {
        cb(null, true);
    } else {
        cb(new Error('Solo se permiten imágenes JPG y PNG'), false);
    }
};

const upload = multer({
    storage: storage,
    fileFilter: fileFilter,
    limits: {
        fileSize: 2 * 1024 * 1024 // Max 2MB
    }
});

// Middleware
app.use(cors());
app.use(bodyParser.json());
// OTA Updates: Serve files from public/updates at /updates path
app.use('/updates', express.static(path.join(__dirname, 'public', 'updates')));
// Cover images: Serve from public/covers
app.use('/covers', express.static(COVERS_DIR));
app.use('/flyers', express.static(FLYERS_DIR));
app.use('/videos', express.static(VIDEOS_DIR));

// --- LOAD BIBLE DATA ---
let bibleRaw = null;  // Raw format {BookName: {ChapterNum: {VerseNum: text}}}
let bibleBooks = [];  // Processed [{id, name, chapters}]
const BIBLE_FILE = path.join(__dirname, 'data', 'rvr1960.json');

// Canonical book order with IDs
const BOOK_ORDER = [
    'Génesis', 'Éxodo', 'Levítico', 'Números', 'Deuteronomio',
    'Josué', 'Jueces', 'Rut', '1 Samuel', '2 Samuel',
    '1 Reyes', '2 Reyes', '1 Crónicas', '2 Crónicas', 'Esdras',
    'Nehemías', 'Ester', 'Job', 'Salmos', 'Proverbios',
    'Eclesiastés', 'Cantares', 'Isaías', 'Jeremías', 'Lamentaciones',
    'Ezequiel', 'Daniel', 'Oseas', 'Joel', 'Amós',
    'Abdías', 'Jonás', 'Miqueas', 'Nahúm', 'Habacuc',
    'Sofonías', 'Hageo', 'Zacarías', 'Malaquías',
    'S. Mateo', 'S. Marcos', 'S. Lucas', 'S.Juan', 'Hechos',
    'Romanos', '1 Corintios', '2 Corintios', 'Gálatas', 'Efesios',
    'Filipenses', 'Colosenses', '1 Tesalonicenses', '2 Tesalonicenses',
    '1 Timoteo', '2 Timoteo', 'Tito', 'Filemón', 'Hebreos',
    'Santiago', '1 Pedro', '2 Pedro', '1 Juan', '2 Juan', '3 Juan',
    'Judas', 'Apocalipsis'
];

function loadBible() {
    try {
        if (fs.existsSync(BIBLE_FILE)) {
            const raw = fs.readFileSync(BIBLE_FILE, 'utf8');
            bibleRaw = JSON.parse(raw);

            // Process into standard format
            bibleBooks = [];
            BOOK_ORDER.forEach((bookName, index) => {
                if (bibleRaw[bookName]) {
                    const bookData = bibleRaw[bookName];
                    const chapterNums = Object.keys(bookData).map(Number).sort((a, b) => a - b);
                    bibleBooks.push({
                        id: index + 1,
                        name: bookName,
                        chapters: chapterNums.length
                    });
                }
            });
            console.log(`Bible loaded: ${bibleBooks.length} books`);
        } else {
            console.log('Bible file not found at:', BIBLE_FILE);
        }
    } catch (e) {
        console.error('Error loading Bible:', e.message);
    }
}
loadBible();

// --- POSTGRESQL CONNECTION ---
// EDITAR AQUI TUS CREDENCIALES DE PGADMIN
const pool = new Pool({
    user: 'postgres',       // Usuario por defecto de Postgres
    host: 'localhost',      // Tu PC
    database: 'mana',       // <--- TIENES QUE CREAR ESTA DB EN PGADMIN
    password: 'cine1989',      // <--- PON TU CONTRASEÑA DE POSTGRES AQUI
    port: 5432,             // Puerto por defecto
});

// Test Connection & Auto-Create Table
pool.connect((err, client, release) => {
    if (err) {
        return console.error('Error connecting to PostgreSQL:', err.message);
    }
    console.log('Connected to PostgreSQL (Localhost).');

    // Create Table if not exists
    // Content Table
    const createTableQuery = `
            CREATE TABLE IF NOT EXISTS content (
                id SERIAL PRIMARY KEY,
                title TEXT NOT NULL,
                type TEXT DEFAULT 'youtube',
                url TEXT NOT NULL,
                is_premiere BOOLEAN DEFAULT FALSE,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
        `;

    client.query(createTableQuery, (err, result) => {
        if (err) {
            release();
            return console.error('Error creating table:', err.message);
        }

        // Migration: Ensure is_premiere exists
        client.query("ALTER TABLE content ADD COLUMN IF NOT EXISTS is_premiere BOOLEAN DEFAULT FALSE;", (err) => {
            if (err) console.error("Migration error:", err.message);
        });

        // Migration: Ensure cover_image exists
        client.query("ALTER TABLE content ADD COLUMN IF NOT EXISTS cover_image TEXT;", (err) => {
            if (err) console.error("Migration cover error:", err.message);
        });

        console.log('Table "content" is ready.');

        // Create Users Table
        const createUsersCtx = `
                CREATE TABLE IF NOT EXISTS users (
                    id SERIAL PRIMARY KEY,
                    name TEXT NOT NULL,
                    email TEXT UNIQUE NOT NULL,
                    password TEXT NOT NULL,
                    role TEXT DEFAULT 'user',
                    avatar TEXT,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                );
            `;
        client.query(createUsersCtx, (err, res) => {
            if (err) {
                console.error('Error creating users table:', err.message);
            } else {
                console.log('Table "users" is ready.');
            }

            // Migration: Ensure avatar exists
            client.query("ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar TEXT;", (err) => {
                if (err) console.error("Migration users error:", err.message);
            });

            // Create User Ads Table (AFTER users table exists)
            const createUserAdsCtx = `
                    CREATE TABLE IF NOT EXISTS user_ads (
                        id SERIAL PRIMARY KEY,
                        user_id INTEGER REFERENCES users(id),
                        flyer_url TEXT NOT NULL,
                        media_type TEXT CHECK (media_type IN ('url', 'video')),
                        media_url TEXT,
                        status TEXT DEFAULT 'pending',
                        payment_id TEXT,
                        paid_at TIMESTAMP,
                        approved_at TIMESTAMP,
                        expires_at TIMESTAMP,
                        rejection_reason TEXT,
                        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                    );
                `;
            client.query(createUserAdsCtx, (err, res) => {
                release(); // Release connection AFTER all queries
                if (err) {
                    console.error('Error creating user_ads table:', err.message);
                } else {
                    console.log('Table "user_ads" is ready.');
                }
            });
        });
    });
});


// --- API ENDPOINTS ---

// 0. Upload Cover Image
app.post('/api/upload', upload.single('cover'), (req, res) => {
    if (!req.file) {
        return res.status(400).json({ error: 'No se subió ningún archivo' });
    }

    // Return the URL to access the uploaded image
    const imageUrl = `/covers/${req.file.filename}`;
    res.json({
        message: 'Imagen subida exitosamente',
        url: imageUrl,
        filename: req.file.filename
    });
});

// 1. Get All Content (auto-expire premiere after 7 days)
app.get('/api/content', async (req, res) => {
    try {
        const result = await pool.query("SELECT * FROM content ORDER BY id DESC");
        const now = new Date();
        const SEVEN_DAYS_MS = 7 * 24 * 60 * 60 * 1000;

        const data = result.rows.map(row => {
            // Auto-expire premiere: if created_at is older than 7 days, set is_premiere to false
            if (row.is_premiere && row.created_at) {
                const createdAt = new Date(row.created_at);
                if (now - createdAt > SEVEN_DAYS_MS) {
                    row.is_premiere = false;
                }
            }
            return row;
        });

        res.json({
            "message": "success",
            "data": data
        });
    } catch (err) {
        res.status(500).json({ "error": err.message });
    }
});

// 2. Add New Content
app.post('/api/content', async (req, res) => {
    const { title, type, url, is_premiere, cover_image } = req.body;

    try {
        const query = 'INSERT INTO content (title, type, url, is_premiere, cover_image) VALUES ($1, $2, $3, $4, $5) RETURNING *';
        const values = [title, type || 'youtube', url, is_premiere || false, cover_image || null];

        const result = await pool.query(query, values);

        res.json({
            "message": "success",
            "data": result.rows[0]
        });
    } catch (err) {
        res.status(500).json({ "error": err.message });
    }
});

// 3. Update Content (PUT)
app.put('/api/content/:id', async (req, res) => {
    const { id } = req.params;
    const { title, url, is_premiere, cover_image } = req.body;

    try {
        const query = 'UPDATE content SET title = $1, url = $2, is_premiere = $3, cover_image = $4 WHERE id = $5 RETURNING *';
        const values = [title, url, is_premiere || false, cover_image || null, id];

        const result = await pool.query(query, values);

        if (result.rows.length === 0) {
            return res.status(404).json({ "error": "Content not found" });
        }

        res.json({
            "message": "success",
            "data": result.rows[0]
        });
    } catch (err) {
        res.status(500).json({ "error": err.message });
    }
});

// 4. Delete Content (DELETE)
app.delete('/api/content/:id', async (req, res) => {
    const { id } = req.params;

    try {
        const query = 'DELETE FROM content WHERE id = $1 RETURNING *';
        const result = await pool.query(query, [id]);

        if (result.rows.length === 0) {
            return res.status(404).json({ "error": "Content not found" });
        }

        res.json({
            "message": "deleted",
            "data": result.rows[0]
        });
    } catch (err) {
        res.status(500).json({ "error": err.message });
    }
});

// --- BIBLE API ENDPOINTS ---

// 5. Get all books
app.get('/api/bible/books', (req, res) => {
    if (bibleBooks.length === 0) {
        return res.status(503).json({ error: 'Bible not loaded' });
    }
    res.json({ message: 'success', data: bibleBooks });
});

// 6. Get a specific chapter
app.get('/api/bible/chapter/:bookId/:chapter', (req, res) => {
    if (!bibleRaw) {
        return res.status(503).json({ error: 'Bible not loaded' });
    }
    const bookId = parseInt(req.params.bookId);
    const chapterNum = req.params.chapter;

    const bookInfo = bibleBooks.find(b => b.id === bookId);
    if (!bookInfo) {
        return res.status(404).json({ error: 'Book not found' });
    }

    const bookData = bibleRaw[bookInfo.name];

    if (!bookData || !bookData[chapterNum]) {
        return res.status(404).json({ error: 'Chapter not found' });
    }

    const chapterData = bookData[chapterNum];
    const verses = Object.keys(chapterData)
        .map(Number)
        .sort((a, b) => a - b)
        .map(verseNum => ({
            verse: verseNum,
            text: chapterData[verseNum].trim()
        }));

    res.json({
        message: 'success',
        book: bookInfo.name,
        chapter: parseInt(chapterNum),
        verses
    });
});

// --- USER ADS ENDPOINTS ---
const userAdsRoutes = require('./routes/userAds')(pool, upload);
app.use('/api/user-ads', userAdsRoutes);

// 7. Get verses with range support (e.g., "7", "7-10")
app.get('/api/bible/verses/:bookId/:chapter/:verseParams', (req, res) => {
    if (!bibleRaw) {
        return res.status(503).json({ error: 'Bible not loaded' });
    }
    const bookId = parseInt(req.params.bookId);
    const chapterNum = req.params.chapter;
    const verseParams = req.params.verseParams; // "7" or "7-10"

    const bookInfo = bibleBooks.find(b => b.id === bookId);
    if (!bookInfo) return res.status(404).json({ error: 'Book not found' });

    const bookData = bibleRaw[bookInfo.name];
    if (!bookData || !bookData[chapterNum]) {
        return res.status(404).json({ error: 'Chapter not found' });
    }

    const chapterData = bookData[chapterNum];

    // Parse range
    let startVerse = 1;
    let endVerse = 9999;

    if (verseParams.includes('-')) {
        const parts = verseParams.split('-');
        startVerse = parseInt(parts[0]);
        endVerse = parts[1] ? parseInt(parts[1]) : 9999;
    } else {
        // If single number "7", it means "7 onwards" based on user request ("desde el 7 en adelante")
        // But user said: "ejemplo: 7-10 deberia mostrar esos versiculos o si solo coloca 7 pues deberia mostrar desde el 7 en adelante"
        startVerse = parseInt(verseParams);
    }

    const verses = Object.keys(chapterData)
        .map(Number)
        .filter(v => v >= startVerse && v <= endVerse)
        .sort((a, b) => a - b)
        .map(verseNum => ({
            verse: verseNum,
            text: chapterData[verseNum].trim()
        }));

    res.json({
        message: 'success',
        book: bookInfo.name,
        chapter: parseInt(chapterNum),
        range: verseParams,
        verses
    });
});

// 8. Reload Bible
app.post('/api/bible/reload', (req, res) => {
    loadBible();
    res.json({ message: bibleBooks.length > 0 ? 'Bible reloaded' : 'Bible file not found' });
});

// --- AUTH API ENDPOINTS ---

// 9. Register User
app.post('/api/users/register', async (req, res) => {
    const { name, email, password } = req.body;
    if (!name || !email || !password) {
        return res.status(400).json({ error: 'All fields are required' });
    }
    try {
        // Check if user exists
        const check = await pool.query('SELECT * FROM users WHERE email = $1', [email]);
        if (check.rows.length > 0) {
            return res.status(400).json({ error: 'Email already registered' });
        }

        const query = 'INSERT INTO users (name, email, password) VALUES ($1, $2, $3) RETURNING id, name, email, role, avatar';
        const result = await pool.query(query, [name, email, password]);

        res.json({ message: 'User registered', user: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// 10. Login User
app.post('/api/users/login', async (req, res) => {
    const { email, password } = req.body;
    try {
        const result = await pool.query('SELECT * FROM users WHERE email = $1', [email]);
        if (result.rows.length === 0) {
            return res.status(401).json({ error: 'Invalid credentials' });
        }
        const user = result.rows[0];
        if (user.password !== password) { // Plain text for now as per env
            return res.status(401).json({ error: 'Invalid credentials' });
        }
        res.json({
            message: 'Login success',
            user: { id: user.id, name: user.name, email: user.email, role: user.role, avatar: user.avatar }
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// 11. Update User Profile
app.put('/api/users/:id', async (req, res) => {
    const { id } = req.params;
    const { name, avatar } = req.body;

    try {
        const query = 'UPDATE users SET name = $1, avatar = $2 WHERE id = $3 RETURNING id, name, email, role, avatar';
        const result = await pool.query(query, [name, avatar, id]);

        if (result.rows.length === 0) {
            return res.status(404).json({ error: 'User not found' });
        }

        res.json({
            message: 'User updated',
            user: result.rows[0]
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// 12. Get All Users (For Admin Panel)
app.get('/api/users', async (req, res) => {
    try {
        const result = await pool.query('SELECT id, name, email, role, avatar, created_at FROM users ORDER BY id DESC');
        res.json({ message: 'success', data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// --- USER ADS ENDPOINTS ---

// Create ad with multipart upload
const adUpload = multer({
    storage: multer.diskStorage({
        destination: (req, file, cb) => {
            if (file.fieldname === 'flyer') {
                cb(null, FLYERS_DIR);
            } else if (file.fieldname === 'video') {
                cb(null, VIDEOS_DIR);
            }
        },
        filename: (req, file, cb) => {
            const uniqueName = `${Date.now()}_${file.originalname.replace(/\s+/g, '_')}`;
            cb(null, uniqueName);
        }
    }),
    fileFilter: (req, file, cb) => {
        if (file.fieldname === 'flyer') {
            const allowedTypes = ['image/jpeg', 'image/jpg', 'image/png'];
            if (allowedTypes.includes(file.mimetype)) {
                cb(null, true);
            } else {
                cb(new Error('Solo se permiten imágenes JPG y PNG para flyer'), false);
            }
        } else if (file.fieldname === 'video') {
            const allowedTypes = ['video/mp4', 'video/mpeg', 'video/quicktime'];
            if (allowedTypes.includes(file.mimetype)) {
                cb(null, true);
            } else {
                cb(new Error('Solo se permiten videos MP4 para video'), false);
            }
        }
    },
    limits: {
        fileSize: 50 * 1024 * 1024 // Max 50MB for videos
    }
});

// 13. Create User Ad
app.post('/api/user-ads', adUpload.fields([{ name: 'flyer', maxCount: 1 }, { name: 'video', maxCount: 1 }]), async (req, res) => {
    console.log('\n=== NEW AD REQUEST ===');
    console.log('Body:', req.body);
    console.log('Files:', req.files);

    try {
        const { user_id, media_type, media_url, is_mock_payment } = req.body;

        console.log('Parsed values:');
        console.log('- user_id:', user_id, typeof user_id);
        console.log('- media_type:', media_type);
        console.log('- media_url:', media_url);
        console.log('- is_mock_payment:', is_mock_payment);

        if (!req.files || !req.files.flyer) {
            console.log('❌ No flyer uploaded');
            return res.status(400).json({ error: 'Flyer is required' });
        }

        const flyerUrl = `/flyers/${req.files.flyer[0].filename}`;
        let videoUrl = null;

        if (media_type === 'video' && req.files.video) {
            videoUrl = `/videos/${req.files.video[0].filename}`;
        }

        const finalMediaUrl = media_type === 'video' ? videoUrl : media_url;

        // Mock payment processing
        const paymentId = is_mock_payment ? `MOCK_${Date.now()}` : null;
        const paidAt = is_mock_payment ? new Date() : null;
        const expiresAt = new Date(Date.now() + 5 * 24 * 60 * 60 * 1000); // 5 days

        console.log('Prepared values for INSERT:');
        console.log('- user_id:', user_id);
        console.log('- flyerUrl:', flyerUrl);
        console.log('- media_type:', media_type);
        console.log('- finalMediaUrl:', finalMediaUrl);
        console.log('- paymentId:', paymentId);
        console.log('- paidAt:', paidAt);
        console.log('- expiresAt:', expiresAt);

        const query = `
            INSERT INTO user_ads (user_id, flyer_url, media_type, media_url, payment_id, paid_at, expires_at, status)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
            RETURNING *
        `;

        console.log('Executing query...');
        const result = await pool.query(query, [
            user_id,
            flyerUrl,
            media_type,
            finalMediaUrl,
            paymentId,
            paidAt,
            expiresAt,
            'pending'
        ]);

        console.log('✅ Ad created successfully:', result.rows[0].id);
        res.json({ message: 'Ad created successfully', data: result.rows[0] });
    } catch (err) {
        console.error('Create ad error:', err);
        console.error('Request body:', req.body);
        console.error('Request files:', req.files);
        res.status(500).json({ error: err.message });
    }
});

// 14. Get All Active Ads (approved, not expired)
app.get('/api/user-ads', async (req, res) => {
    try {
        const query = `
            SELECT ua.*, u.name as user_name, u.avatar as user_avatar
            FROM user_ads ua
            LEFT JOIN users u ON ua.user_id = u.id
            WHERE ua.status = 'approved' AND ua.expires_at > NOW()
            ORDER BY ua.approved_at DESC
        `;
        const result = await pool.query(query);
        res.json({ message: 'success', data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// 15. Get Pending Ads (for admin)
app.get('/api/user-ads/pending', async (req, res) => {
    try {
        const query = `
            SELECT ua.*, u.name as user_name, u.email as user_email
            FROM user_ads ua
            LEFT JOIN users u ON ua.user_id = u.id
            WHERE ua.status = 'pending'
            ORDER BY ua.created_at DESC
        `;
        const result = await pool.query(query);
        res.json({ message: 'success', data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// 16. Approve Ad
app.put('/api/user-ads/:id/approve', async (req, res) => {
    try {
        const { id } = req.params;
        const query = `
            UPDATE user_ads
            SET status = 'approved', approved_at = NOW()
            WHERE id = $1
            RETURNING *
        `;
        const result = await pool.query(query, [id]);

        if (result.rows.length === 0) {
            return res.status(404).json({ error: 'Ad not found' });
        }

        res.json({ message: 'Ad approved', data: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// 17. Reject Ad
app.put('/api/user-ads/:id/reject', async (req, res) => {
    try {
        const { id } = req.params;
        const { reason } = req.body;
        const query = `
            UPDATE user_ads
            SET status = 'rejected', rejection_reason = $2
            WHERE id = $1
            RETURNING *
        `;
        const result = await pool.query(query, [id, reason || 'No especificado']);

        if (result.rows.length === 0) {
            return res.status(404).json({ error: 'Ad not found' });
        }

        res.json({ message: 'Ad rejected', data: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Start Server
app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server running on port ${PORT}`);
    console.log(`- Local API: http://localhost:${PORT}/api/content`);
    console.log(`- Bible API: http://localhost:${PORT}/api/bible/books`);
});
