// Script to download full RVR1960 Bible from bolls.life API
// Run with: node download_bible.js

const https = require('https');
const fs = require('fs');
const path = require('path');

const TRANSLATION = 'RVR1960';
const OUTPUT_FILE = path.join(__dirname, 'data', 'rvr1960.json');

// Standard 66 books with chapter counts
const BOOKS = [
    { id: 1, name: "Génesis", chapters: 50 },
    { id: 2, name: "Éxodo", chapters: 40 },
    { id: 3, name: "Levítico", chapters: 27 },
    { id: 4, name: "Números", chapters: 36 },
    { id: 5, name: "Deuteronomio", chapters: 34 },
    { id: 6, name: "Josué", chapters: 24 },
    { id: 7, name: "Jueces", chapters: 21 },
    { id: 8, name: "Rut", chapters: 4 },
    { id: 9, name: "1 Samuel", chapters: 31 },
    { id: 10, name: "2 Samuel", chapters: 24 },
    { id: 11, name: "1 Reyes", chapters: 22 },
    { id: 12, name: "2 Reyes", chapters: 25 },
    { id: 13, name: "1 Crónicas", chapters: 29 },
    { id: 14, name: "2 Crónicas", chapters: 36 },
    { id: 15, name: "Esdras", chapters: 10 },
    { id: 16, name: "Nehemías", chapters: 13 },
    { id: 17, name: "Ester", chapters: 10 },
    { id: 18, name: "Job", chapters: 42 },
    { id: 19, name: "Salmos", chapters: 150 },
    { id: 20, name: "Proverbios", chapters: 31 },
    { id: 21, name: "Eclesiastés", chapters: 12 },
    { id: 22, name: "Cantares", chapters: 8 },
    { id: 23, name: "Isaías", chapters: 66 },
    { id: 24, name: "Jeremías", chapters: 52 },
    { id: 25, name: "Lamentaciones", chapters: 5 },
    { id: 26, name: "Ezequiel", chapters: 48 },
    { id: 27, name: "Daniel", chapters: 12 },
    { id: 28, name: "Oseas", chapters: 14 },
    { id: 29, name: "Joel", chapters: 3 },
    { id: 30, name: "Amós", chapters: 9 },
    { id: 31, name: "Abdías", chapters: 1 },
    { id: 32, name: "Jonás", chapters: 4 },
    { id: 33, name: "Miqueas", chapters: 7 },
    { id: 34, name: "Nahúm", chapters: 3 },
    { id: 35, name: "Habacuc", chapters: 3 },
    { id: 36, name: "Sofonías", chapters: 3 },
    { id: 37, name: "Hageo", chapters: 2 },
    { id: 38, name: "Zacarías", chapters: 14 },
    { id: 39, name: "Malaquías", chapters: 4 },
    { id: 40, name: "Mateo", chapters: 28 },
    { id: 41, name: "Marcos", chapters: 16 },
    { id: 42, name: "Lucas", chapters: 24 },
    { id: 43, name: "Juan", chapters: 21 },
    { id: 44, name: "Hechos", chapters: 28 },
    { id: 45, name: "Romanos", chapters: 16 },
    { id: 46, name: "1 Corintios", chapters: 16 },
    { id: 47, name: "2 Corintios", chapters: 13 },
    { id: 48, name: "Gálatas", chapters: 6 },
    { id: 49, name: "Efesios", chapters: 6 },
    { id: 50, name: "Filipenses", chapters: 4 },
    { id: 51, name: "Colosenses", chapters: 4 },
    { id: 52, name: "1 Tesalonicenses", chapters: 5 },
    { id: 53, name: "2 Tesalonicenses", chapters: 3 },
    { id: 54, name: "1 Timoteo", chapters: 6 },
    { id: 55, name: "2 Timoteo", chapters: 4 },
    { id: 56, name: "Tito", chapters: 3 },
    { id: 57, name: "Filemón", chapters: 1 },
    { id: 58, name: "Hebreos", chapters: 13 },
    { id: 59, name: "Santiago", chapters: 5 },
    { id: 60, name: "1 Pedro", chapters: 5 },
    { id: 61, name: "2 Pedro", chapters: 3 },
    { id: 62, name: "1 Juan", chapters: 5 },
    { id: 63, name: "2 Juan", chapters: 1 },
    { id: 64, name: "3 Juan", chapters: 1 },
    { id: 65, name: "Judas", chapters: 1 },
    { id: 66, name: "Apocalipsis", chapters: 22 },
];

function fetchChapter(bookId, chapter) {
    return new Promise((resolve, reject) => {
        const url = `https://bolls.life/get-text/${TRANSLATION}/${bookId}/${chapter}/`;
        https.get(url, (res) => {
            let data = '';
            res.on('data', chunk => data += chunk);
            res.on('end', () => {
                try {
                    resolve(JSON.parse(data));
                } catch (e) {
                    console.error(`Error parsing ${bookId}:${chapter}`);
                    resolve([]);
                }
            });
        }).on('error', reject);
    });
}

async function downloadBible() {
    console.log('Downloading RVR1960 Bible...');
    const bible = { books: [] };

    for (const book of BOOKS) {
        console.log(`Downloading ${book.name}...`);
        const chapters = [];

        for (let ch = 1; ch <= book.chapters; ch++) {
            const verses = await fetchChapter(book.id, ch);
            chapters.push({
                chapter: ch,
                verses: verses.map(v => ({ verse: v.verse, text: v.text }))
            });
            // Small delay to be nice to the API
            await new Promise(r => setTimeout(r, 100));
        }

        bible.books.push({
            id: book.id,
            name: book.name,
            chapters: chapters
        });
    }

    fs.writeFileSync(OUTPUT_FILE, JSON.stringify(bible, null, 2), 'utf8');
    console.log(`Bible saved to ${OUTPUT_FILE}`);
}

downloadBible().catch(console.error);
