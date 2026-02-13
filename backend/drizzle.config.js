require('dotenv').config();

/** @type {import('drizzle-kit').Config} */
module.exports = {
    schema: './db/schema.js',
    out: './drizzle',          // Migration output folder
    dialect: 'postgresql',
    dbCredentials: {
        host: process.env.DB_HOST || 'localhost',
        port: parseInt(process.env.DB_PORT || '5432'),
        user: process.env.DB_USER || 'postgres',
        password: process.env.DB_PASSWORD || 'cine1989',
        database: process.env.DB_NAME || 'mana',
        ssl: false,
    },
};
