const { Pool } = require('pg');

const pool = new Pool({
    user: 'postgres',
    host: 'localhost',
    database: 'mana',
    password: 'cine1989',
    port: 5432,
});

async function testDatabase() {
    try {
        console.log('🔍 Testing PostgreSQL connection...');

        const client = await pool.connect();
        console.log('✅ Connected to PostgreSQL');

        // Check if user_ads table exists
        const tableCheck = await client.query(`
            SELECT EXISTS (
                SELECT FROM information_schema.tables 
                WHERE table_name = 'user_ads'
            );
        `);

        if (tableCheck.rows[0].exists) {
            console.log('✅ Table user_ads EXISTS');

            // Show columns
            const columns = await client.query(`
                SELECT column_name, data_type, is_nullable
                FROM information_schema.columns
                WHERE table_name = 'user_ads'
                ORDER BY ordinal_position;
            `);

            console.log('\n📋 Table structure:');
            columns.rows.forEach(col => {
                console.log(`  - ${col.column_name} (${col.data_type}, nullable: ${col.is_nullable})`);
            });

            // Count rows
            const count = await client.query('SELECT COUNT(*) FROM user_ads');
            console.log(`\n📊 Total ads: ${count.rows[0].count}`);

        } else {
            console.log('❌ Table user_ads DOES NOT EXIST');
            console.log('Creating table now...');

            await client.query(`
                CREATE TABLE user_ads (
                    id SERIAL PRIMARY KEY,
                    user_id INTEGER,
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

            console.log('✅ Table created successfully!');
        }

        client.release();
        pool.end();

    } catch (error) {
        console.error('❌ Error:', error.message);
        console.error('\nFull error:', error);
        pool.end();
    }
}

testDatabase();
