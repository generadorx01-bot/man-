const fs = require('fs');
const path = require('path');

const pubspecPath = path.join(__dirname, 'pubspec.yaml');

try {
    let content = fs.readFileSync(pubspecPath, 'utf8');

    // Regex to find 'version: 1.0.0+1'
    const versionRegex = /^version: (\d+)\.(\d+)\.(\d+)\+(\d+)/m;
    const match = content.match(versionRegex);

    if (match) {
        let major = parseInt(match[1]);
        let minor = parseInt(match[2]);
        let patch = parseInt(match[3]);
        let build = parseInt(match[4]);

        // Increment Patch and Build Number
        patch++;
        build++;

        const newVersion = `${major}.${minor}.${patch}+${build}`;
        const newLine = `version: ${newVersion}`;

        content = content.replace(versionRegex, newLine);
        fs.writeFileSync(pubspecPath, content, 'utf8');

        console.log(`Version updated to: ${newVersion}`);
    } else {
        console.error('Could not find version in pubspec.yaml');
        process.exit(1);
    }

} catch (err) {
    console.error('Error updating version:', err);
    process.exit(1);
}
