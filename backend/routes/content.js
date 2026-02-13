const express = require('express');
const router = express.Router();

module.exports = (pool, upload, bibleBooks) => {

    // --- FIX: Set expires_at for any premiere content that has null expires_at ---
    (async () => {
        try {
            const result = await pool.query(
                `UPDATE content SET expires_at = NOW() + INTERVAL '5 days' WHERE is_premiere = TRUE AND expires_at IS NULL`
            );
            if (result.rowCount > 0) {
                console.log(`[FIX] Set expires_at for ${result.rowCount} premiere content(s) with null expiration.`);
            }
        } catch (e) {
            console.error('[FIX] Error fixing null expires_at:', e.message);
        }
    })();

    // --- 1. SMART HOME DATA (The Core Feature) ---
    router.get('/home-data', async (req, res) => {
        try {
            let verseData = {
                text: "En el principio creó Dios los cielos y la tierra.",
                ref: "Génesis 1:1",
                book: "Génesis",
                chapter: 1
            };

            if (bibleBooks && bibleBooks.length > 0) {
                const book = bibleBooks[Math.floor(Math.random() * bibleBooks.length)];
                const chapter = Math.floor(Math.random() * book.chapters) + 1;
                verseData = {
                    ref: `${book.name} ${chapter}`,
                    book: book.name,
                    chapter: chapter
                };
            }

            const getContent = async (type, isPremiere) => {
                let query = '';
                let params = [type];

                if (isPremiere) {
                    query = `
                        SELECT * FROM content 
                        WHERE type = $1 
                        AND is_premiere = TRUE 
                        AND expires_at > NOW()
                        ORDER BY created_at DESC LIMIT 1
                    `;
                } else {
                    // Normal:
                    // 1. Tags match Verse (Priority 1)
                    // 2. OR Just latest normal (Priority 2 - Fallback)
                    // We can do this in one query with sorting

                    // We need to construct a dynamic query for tags
                    // For simplicity, let's just fetch latest normal for now and filter manually? 
                    // No, SQL is better.

                    // Complex logic:
                    // (is_premiere = FALSE OR expires_at < NOW())
                    // AND (tags LIKE any keyword) -> Rank 1
                    // ELSE -> Rank 2

                    // Let's keep it simple: Try to find a Match first.
                    // If no match, get latest.

                    // 1. Try Match
                    const matchQuery = `
                        SELECT * FROM content
                        WHERE type = $1
                        AND (is_premiere = FALSE OR expires_at < NOW())
                        AND (tags ILIKE $2 OR tags ILIKE $3)
                        ORDER BY created_at DESC LIMIT 1
                    `;

                    // We use the book name as main tag
                    const matchResult = await pool.query(matchQuery, [type, `%${verseData.book}%`, `%${verseData.book} ${verseData.chapter}%`]);

                    if (matchResult.rows.length > 0) return matchResult.rows[0];

                    // 2. Fallback: Latest Normal (Prioritizing Manual Uploads)
                    const fallbackQuery = `
                        SELECT * FROM content
                        WHERE type = $1
                        AND (is_premiere = FALSE OR expires_at < NOW())
                        ORDER BY manual_priority DESC, created_at DESC LIMIT 1
                    `;
                    const fallbackResult = await pool.query(fallbackQuery, [type]);
                    return fallbackResult.rows[0];
                }

                const result = await pool.query(query, params);
                return result.rows[0];
            };

            const [
                ytPremiere, ytNormal,
                spPremiere, spNormal,
                msgPremiere, msgNormal
            ] = await Promise.all([
                getContent('youtube', true),
                getContent('youtube', false),
                getContent('spotify', true),
                getContent('spotify', false),
                getContent('message', true),
                getContent('message', false)
            ]);



            res.json({
                verse: verseData,
                content: {
                    youtube: { premiere: ytPremiere, normal: ytNormal },
                    spotify: { premiere: spPremiere, normal: spNormal },
                    message: { premiere: msgPremiere, normal: msgNormal }
                }
            });

        } catch (err) {
            console.error("HOME DATA ERROR:", err);
            res.status(500).json({ error: err.message });
        }
    });

    // --- 2. UPLOAD CONTENT (Admin) ---
    router.post('/', async (req, res) => {
        const { title, type, url, is_premiere, duration_days, tags, channel_name, manual_priority } = req.body;

        // Validation...

        try {
            let expiresAt = null;
            if (is_premiere) {
                const days = parseInt(duration_days) || 5; // Default 5 days
                expiresAt = new Date();
                expiresAt.setDate(expiresAt.getDate() + days);
            }

            const query = `
                INSERT INTO content (title, type, url, is_premiere, expires_at, tags, channel_name, manual_priority, cover_image)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
                RETURNING *
            `;
            const values = [title, type || 'youtube', url, is_premiere || false, expiresAt, tags, channel_name, manual_priority || false, req.body.cover_image];

            const result = await pool.query(query, values);
            res.json({ message: 'Contenido guardado', data: result.rows[0] });

        } catch (err) {
            console.error(err);
            res.status(500).json({ error: err.message });
        }
    });

    // --- 3. LIST CONTENT (Admin/App Library) ---
    router.get('/', async (req, res) => {
        const { page = 1, limit = 25, search = '', type = '' } = req.query;
        const offset = (page - 1) * limit;

        try {
            let query = `SELECT * FROM content`;
            let params = [];
            let conditions = [];

            if (search) {
                params.push(`%${search}%`);
                conditions.push(`(title ILIKE $${params.length} OR tags ILIKE $${params.length})`);
            }

            if (type && type !== 'all') {
                params.push(type);
                conditions.push(`type = $${params.length}`);
            }

            if (conditions.length > 0) {
                query += ` WHERE ` + conditions.join(' AND ');
            }

            query += ` ORDER BY created_at DESC LIMIT $${params.length + 1} OFFSET $${params.length + 2}`;
            params.push(limit, offset);

            const result = await pool.query(query, params);
            res.json({ data: result.rows });
        } catch (err) {
            res.status(500).json({ error: err.message });
        }
    });

    return router;
};
