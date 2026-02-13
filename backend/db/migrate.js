/**
 * db/migrate.js
 * Auto-migration + seed on server startup.
 * Called from server.js — no manual steps needed.
 */
const { db, pool, schema } = require('./index');
const { sql } = require('drizzle-orm');

async function createTables() {
    console.log('[DB] Running auto-migration...');

    // Content table
    await pool.query(`
        CREATE TABLE IF NOT EXISTS content (
            id SERIAL PRIMARY KEY,
            title TEXT NOT NULL,
            type TEXT DEFAULT 'youtube',
            url TEXT NOT NULL,
            is_premiere BOOLEAN DEFAULT FALSE,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            cover_image TEXT,
            tags TEXT,
            expires_at TIMESTAMP,
            channel_name TEXT,
            manual_priority BOOLEAN DEFAULT FALSE
        );
    `);
    console.log('[DB] Table "content" ready.');

    // Users table
    await pool.query(`
        CREATE TABLE IF NOT EXISTS users (
            id SERIAL PRIMARY KEY,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            role TEXT DEFAULT 'user',
            avatar TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        );
    `);
    console.log('[DB] Table "users" ready.');

    // User Ads table
    await pool.query(`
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
    `);
    console.log('[DB] Table "user_ads" ready.');

    // Channels table
    await pool.query(`
        CREATE TABLE IF NOT EXISTS channels (
            id SERIAL PRIMARY KEY,
            platform TEXT UNIQUE NOT NULL,
            url TEXT,
            is_active BOOLEAN DEFAULT TRUE,
            label TEXT
        );
    `);
    console.log('[DB] Table "channels" ready.');

    // News table
    await pool.query(`
        CREATE TABLE IF NOT EXISTS news (
            id SERIAL PRIMARY KEY,
            title TEXT NOT NULL,
            subtitle TEXT,
            description TEXT,
            image_url TEXT,
            video_url TEXT,
            action_url TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            is_active BOOLEAN DEFAULT TRUE
        );
    `);
    console.log('[DB] Table "news" ready.');

    // Column migrations (safe to re-run)
    const migrations = [
        "ALTER TABLE content ADD COLUMN IF NOT EXISTS is_premiere BOOLEAN DEFAULT FALSE;",
        "ALTER TABLE content ADD COLUMN IF NOT EXISTS cover_image TEXT;",
        "ALTER TABLE content ADD COLUMN IF NOT EXISTS tags TEXT;",
        "ALTER TABLE content ADD COLUMN IF NOT EXISTS expires_at TIMESTAMP;",
        "ALTER TABLE content ADD COLUMN IF NOT EXISTS channel_name TEXT;",
        "ALTER TABLE content ADD COLUMN IF NOT EXISTS manual_priority BOOLEAN DEFAULT FALSE;",
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar TEXT;",
    ];

    for (const q of migrations) {
        try { await pool.query(q); } catch (e) { /* column already exists */ }
    }
    console.log('[DB] Column migrations applied.');
}

async function seed() {
    // Seed default channels if empty
    const { rows } = await pool.query('SELECT COUNT(*) as count FROM channels');
    if (parseInt(rows[0].count) === 0) {
        console.log('[DB] Seeding default channels...');
        const defaults = [
            ['youtube', 'YouTube', 'https://youtube.com'],
            ['spotify', 'Spotify', 'https://spotify.com'],
            ['apple', 'Apple Music', 'https://music.apple.com'],
            ['deezer', 'Deezer', 'https://deezer.com'],
        ];
        for (const [platform, label, url] of defaults) {
            await pool.query(
                'INSERT INTO channels (platform, label, url) VALUES ($1, $2, $3) ON CONFLICT (platform) DO NOTHING',
                [platform, label, url]
            );
        }
        console.log('[DB] Channels seeded.');
    }
}

async function runMigrations() {
    try {
        await createTables();
        await seed();
        console.log('[DB] ✅ Database ready.');
    } catch (err) {
        console.error('[DB] ❌ Migration error:', err.message);
        throw err;
    }
}

module.exports = { runMigrations };
