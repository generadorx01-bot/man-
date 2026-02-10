const { Pool } = require('pg');

const pool = new Pool({
    user: 'postgres',
    host: 'localhost',
    database: 'mana',
    password: 'cine1989',
    port: 5432,
});

async function checkUsers() {
    try {
        const client = await pool.connect();

        // Check if users table exists
        const tableCheck = await client.query(`
            SELECT EXISTS (
                SELECT FROM information_schema.tables 
                WHERE table_name = 'users'
            );
        `);

        if (tableCheck.rows[0].exists) {
            console.log('✅ Table users EXISTS\n');

            const users = await client.query('SELECT id, name, email, role FROM users LIMIT 5');

            if (users.rows.length === 0) {
                console.log('❌ NO USERS IN DATABASE');
                console.log('\nCreating test user...');

                await client.query(`
                    INSERT INTO users (name, email, password, role) 
                    VALUES ('Test User', 'test@test.com', '123456', 'user')
                    RETURNING id, name, email
                `);

                console.log('✅ Test user created!');

            } else {
                console.log('📋 Users in database:');
                users.rows.forEach(u => {
                    console.log(`  - ID: ${u.id}, Name: ${u.name}, Email: ${u.email}, Role: ${u.role}`);
                });
            }
        } else {
            console.log('❌ Table users DOES NOT EXIST');
        }

        client.release();
        pool.end();

    } catch (error) {
        console.error('❌ Error:', error.message);
        pool.end();
    }
}

checkUsers();
