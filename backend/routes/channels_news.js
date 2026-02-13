const express = require('express');
const router = express.Router();

module.exports = (pool, upload) => {

    // --- CHANNELS ENDPOINTS ---

    // 1. Get All Channels
    router.get('/channels', async (req, res) => {
        try {
            const result = await pool.query('SELECT * FROM channels ORDER BY id ASC');
            res.json({ message: 'success', data: result.rows });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // 2. Update Channel
    router.put('/channels/:id', async (req, res) => {
        const { id } = req.params;
        const { url, is_active } = req.body;
        try {
            const query = 'UPDATE channels SET url = $1, is_active = $2 WHERE id = $3 RETURNING *';
            const result = await pool.query(query, [url, is_active, id]);
            if (result.rows.length === 0) return res.status(404).json({ error: 'Channel not found' });
            res.json({ message: 'Channel updated', data: result.rows[0] });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // --- NEWS ENDPOINTS ---

    // 3. Get Active News (Public)
    router.get('/news', async (req, res) => {
        try {
            const query = 'SELECT * FROM news WHERE is_active = TRUE ORDER BY created_at DESC';
            const result = await pool.query(query);
            res.json({ message: 'success', data: result.rows });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // 4. Create News (Admin) - Supports Metadata & Media
    router.post('/news', upload.single('image'), async (req, res) => {
        const { title, subtitle, description, video_url, action_url } = req.body;
        let image_url = null;

        if (req.file) {
            image_url = `/covers/${req.file.filename}`;
        }

        try {
            const query = `
                INSERT INTO news (title, subtitle, description, image_url, video_url, action_url)
                VALUES ($1, $2, $3, $4, $5, $6)
                RETURNING *
            `;
            const values = [title, subtitle, description, image_url, video_url, action_url];
            const result = await pool.query(query, values);
            res.json({ message: 'News created', data: result.rows[0] });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // 5. Delete News (Admin)
    router.delete('/news/:id', async (req, res) => {
        const { id } = req.params;
        try {
            const result = await pool.query('DELETE FROM news WHERE id = $1 RETURNING *', [id]);
            if (result.rows.length === 0) return res.status(404).json({ error: 'News not found' });
            res.json({ message: 'News deleted', data: result.rows[0] });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    return router;
};
