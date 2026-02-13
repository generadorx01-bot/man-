require('dotenv').config({ path: require('path').resolve(__dirname, '..', '.env') });
const { drizzle } = require('drizzle-orm/node-postgres');
const { Pool } = require('pg');
const schema = require('./schema');

// Build connection string from env vars (Docker-ready) or fall back to defaults
const pool = new Pool({
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT || '5432'),
    user: process.env.DB_USER || 'postgres',
    password: process.env.DB_PASSWORD || 'cine1989',
    database: process.env.DB_NAME || 'mana',
    ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false,
});

const db = drizzle(pool, { schema });

module.exports = { db, pool, schema };
