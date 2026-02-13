const express = require('express');
const router = express.Router();
const path = require('path');
const fs = require('fs');

module.exports = (pool, upload) => {

    // --- PUBLIC ENDPOINTS ---

    // 1. Create a new Ad (User)
    router.post('/', upload.fields([{ name: 'flyer', maxCount: 1 }, { name: 'video', maxCount: 1 }]), async (req, res) => {
        // ... existing user logic ...
        const { user_id, media_type, media_url, is_mock_payment } = req.body;
        // ... (keep existing implementation)
        const flyerFiles = req.files['flyer'];
        const videoFiles = req.files['video'];

        if (!flyerFiles || flyerFiles.length === 0) {
            return res.status(400).json({ error: 'El flyer es obligatorio' });
        }

        const flyerUrl = `/covers/${flyerFiles[0].filename}`;

        // Handle Video Upload if applicable
        let finalMediaUrl = media_url;
        if (media_type === 'video' && videoFiles && videoFiles.length > 0) {
            finalMediaUrl = `/videos/${videoFiles[0].filename}`;
        }

        try {
            // MOCK PAYMENT LOGIC (Simulated)
            const status = 'pending';
            const paymentId = is_mock_payment ? `MOCK_TX_${Date.now()}` : null;
            const paidAt = is_mock_payment ? new Date() : null;

            const query = `
                INSERT INTO user_ads (user_id, flyer_url, media_type, media_url, status, payment_id, paid_at)
                VALUES ($1, $2, $3, $4, $5, $6, $7)
                RETURNING *
            `;
            const values = [user_id, flyerUrl, media_type, finalMediaUrl, status, paymentId, paidAt];

            const result = await pool.query(query, values);

            res.json({
                message: 'Anuncio creado y pago simulado exitosamente. Esperando aprobación.',
                data: result.rows[0]
            });

        } catch (err) {
            console.error(err);
            res.status(500).json({ error: err.message });
        }
    });

    // 1.5 Create Ad (Admin - Auto Approved)
    router.post('/admin', upload.fields([{ name: 'flyer', maxCount: 1 }, { name: 'video', maxCount: 1 }]), async (req, res) => {
        const { media_type, media_url } = req.body;
        const flyerFiles = req.files['flyer'];
        const videoFiles = req.files['video'];

        if (!flyerFiles || flyerFiles.length === 0) {
            return res.status(400).json({ error: 'El flyer es obligatorio' });
        }

        const flyerUrl = `/covers/${flyerFiles[0].filename}`;
        let finalMediaUrl = media_url;
        if (media_type === 'video' && videoFiles && videoFiles.length > 0) {
            finalMediaUrl = `/videos/${videoFiles[0].filename}`;
        }

        try {
            const status = 'approved';
            const approvedAt = new Date();
            const expiresAt = new Date(Date.now() + 5 * 24 * 60 * 60 * 1000); // 5 days default

            const query = `
                INSERT INTO user_ads (user_id, flyer_url, media_type, media_url, status, approved_at, expires_at)
                VALUES ($1, $2, $3, $4, $5, $6, $7)
                RETURNING *
            `;
            const values = [null, flyerUrl, media_type, finalMediaUrl, status, approvedAt, expiresAt];

            const result = await pool.query(query, values);
            res.json({ message: 'Anuncio de Admin creado y aprobado.', data: result.rows[0] });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // 2. Get Approved and Active Ads (Public/App)
    router.get('/', async (req, res) => {
        try {
            const query = `
                SELECT ua.*, u.name as user_name, u.avatar as user_avatar
                FROM user_ads ua
                LEFT JOIN users u ON ua.user_id = u.id
                WHERE ua.status = 'approved' 
                AND ua.expires_at > NOW()
                ORDER BY ua.approved_at DESC
            `;
            const result = await pool.query(query);
            res.json({ message: 'success', data: result.rows });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // --- ADMIN ENDPOINTS (Should be protected in prod) ---

    // 3. Get Pending Ads (Admin)
    router.get('/pending', async (req, res) => {
        try {
            const query = `
                SELECT ua.*, u.name as user_name, u.email as user_email
                FROM user_ads ua
                LEFT JOIN users u ON ua.user_id = u.id
                WHERE ua.status = 'pending'
                ORDER BY ua.created_at ASC
            `;
            const result = await pool.query(query);
            res.json({ message: 'success', data: result.rows });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // 4. Approve Ad (Admin)
    router.put('/:id/approve', async (req, res) => {
        const { id } = req.params;
        try {
            // Set expires_at to 5 days from NOW
            const query = `
                UPDATE user_ads 
                SET status = 'approved', 
                    approved_at = NOW(), 
                    expires_at = NOW() + INTERVAL '5 days'
                WHERE id = $1
                RETURNING *
            `;
            const result = await pool.query(query, [id]);

            if (result.rows.length === 0) return res.status(404).json({ error: 'Ad not found' });

            res.json({ message: 'Ad approved', data: result.rows[0] });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    // 5. Reject Ad (Admin)
    router.put('/:id/reject', async (req, res) => {
        const { id } = req.params;
        const { reason } = req.body;
        try {
            const query = `
                UPDATE user_ads 
                SET status = 'rejected', 
                    rejection_reason = $2
                WHERE id = $1
                RETURNING *
            `;
            const result = await pool.query(query, [id, reason]);

            if (result.rows.length === 0) return res.status(404).json({ error: 'Ad not found' });

            res.json({ message: 'Ad rejected', data: result.rows[0] });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    return router;
};
