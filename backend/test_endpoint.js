const FormData = require('form-data');
const fs = require('fs');
const http = require('http');

// Create a test image file
const testImagePath = './test_flyer.png';
const buffer = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');
fs.writeFileSync(testImagePath, buffer);

const form = new FormData();
form.append('user_id', '1');
form.append('media_type', 'url');
form.append('media_url', 'https://youtube.be/test');
form.append('is_mock_payment', 'true');
form.append('flyer', fs.createReadStream(testImagePath));

const options = {
    method: 'POST',
    host: '192.168.0.2',
    port: 3001,
    path: '/api/user-ads',
    headers: form.getHeaders()
};

console.log('📤 Sending test request to /api/user-ads...\n');

const req = http.request(options, (res) => {
    console.log(`📥 Status: ${res.statusCode}`);
    console.log(`📥 Headers:`, res.headers);

    let data = '';
    res.on('data', (chunk) => {
        data += chunk;
    });

    res.on('end', () => {
        console.log(`\n📄 Response Body:`);
        try {
            console.log(JSON.parse(data));
        } catch (e) {
            console.log(data);
        }

        // Cleanup
        fs.unlinkSync(testImagePath);
    });
});

req.on('error', (e) => {
    console.error(`❌ Request error: ${e.message}`);
    fs.unlinkSync(testImagePath);
});

form.pipe(req);
