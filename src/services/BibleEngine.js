// This simulates a Full Bible Database. 
// In production, this would be a 5MB JSON file loaded on startup.
// Full Bible Structure (Old & New Testament)
const BIBLE_BOOKS = [
    // Antiguo Testamento
    { name: "Génesis", chapters: 50 }, { name: "Éxodo", chapters: 40 },
    { name: "Levítico", chapters: 27 }, { name: "Números", chapters: 36 },
    { name: "Deuteronomio", chapters: 34 }, { name: "Josué", chapters: 24 },
    { name: "Jueces", chapters: 21 }, { name: "Rut", chapters: 4 },
    { name: "1 Samuel", chapters: 31 }, { name: "2 Samuel", chapters: 24 },
    { name: "1 Reyes", chapters: 22 }, { name: "2 Reyes", chapters: 25 },
    { name: "1 Crónicas", chapters: 29 }, { name: "2 Crónicas", chapters: 36 },
    { name: "Esdras", chapters: 10 }, { name: "Nehemías", chapters: 13 },
    { name: "Ester", chapters: 10 }, { name: "Job", chapters: 42 },
    { name: "Salmos", chapters: 150 }, { name: "Proverbios", chapters: 31 },
    { name: "Eclesiastés", chapters: 12 }, { name: "Cantares", chapters: 8 },
    { name: "Isaías", chapters: 66 }, { name: "Jeremías", chapters: 52 },
    { name: "Lamentaciones", chapters: 5 }, { name: "Ezequiel", chapters: 48 },
    { name: "Daniel", chapters: 12 }, { name: "Oseas", chapters: 14 },
    { name: "Joel", chapters: 3 }, { name: "Amós", chapters: 9 },
    { name: "Abdías", chapters: 1 }, { name: "Jonás", chapters: 4 },
    { name: "Miqueas", chapters: 7 }, { name: "Nahúm", chapters: 3 },
    { name: "Habacuc", chapters: 3 }, { name: "Sofonías", chapters: 3 },
    { name: "Hageo", chapters: 2 }, { name: "Zacarías", chapters: 14 },
    { name: "Malaquías", chapters: 4 },
    // Nuevo Testamento
    { name: "Mateo", chapters: 28 }, { name: "Marcos", chapters: 16 },
    { name: "Lucas", chapters: 24 }, { name: "Juan", chapters: 21 },
    { name: "Hechos", chapters: 28 }, { name: "Romanos", chapters: 16 },
    { name: "1 Corintios", chapters: 16 }, { name: "2 Corintios", chapters: 13 },
    { name: "Gálatas", chapters: 6 }, { name: "Efesios", chapters: 6 },
    { name: "Filipenses", chapters: 4 }, { name: "Colosenses", chapters: 4 },
    { name: "1 Tesalonicenses", chapters: 5 }, { name: "2 Tesalonicenses", chapters: 3 },
    { name: "1 Timoteo", chapters: 6 }, { name: "2 Timoteo", chapters: 4 },
    { name: "Tito", chapters: 3 }, { name: "Filemón", chapters: 1 },
    { name: "Hebreos", chapters: 13 }, { name: "Santiago", chapters: 5 },
    { name: "1 Pedro", chapters: 5 }, { name: "2 Pedro", chapters: 3 },
    { name: "1 Juan", chapters: 5 }, { name: "2 Juan", chapters: 1 },
    { name: "3 Juan", chapters: 1 }, { name: "Judas", chapters: 1 },
    { name: "Apocalipsis", chapters: 22 }
];

// A curated list of "Golden Verses" to ensure quality random results for this demo
// Real app would fetch specific text from the full JSON based on Book/Chapter/Verse
const GOLDEN_VERSES = [
    { text: "En el principio creó Dios los cielos y la tierra.", ref: "Génesis 1:1" },
    { text: "Jehová es mi pastor; nada me faltará.", ref: "Salmos 23:1" },
    { text: "Lámpara es a mis pies tu palabra, y lumbrera a mi camino.", ref: "Salmos 119:105" },
    { text: "Fíate de Jehová de todo tu corazón, y no te apoyes en tu propia prudencia.", ref: "Proverbios 3:5" },
    { text: "Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito...", ref: "Juan 3:16" },
    { text: "Y sabemos que a los que aman a Dios, todas las cosas les ayudan a bien.", ref: "Romanos 8:28" },
    { text: "Mira que te mando que te esfuerces y seas valiente; no temas ni desmayes.", ref: "Josué 1:9" },
    { text: "Todo lo puedo en Cristo que me fortalece.", ref: "Filipenses 4:13" },
    { text: "Mas buscad primeramente el reino de Dios y su justicia, y todas estas cosas os serán añadidas.", ref: "Mateo 6:33" },
    { text: "He aquí, yo estoy a la puerta y llamo; si alguno oye mi voz y abre la puerta, entraré a él.", ref: "Apocalipsis 3:20" }
];

export const BibleEngine = {
    // The 'Brain' that picks the verse automatically
    autoSelect: () => {
        // Logic: Pick a random Golden Verse
        // Future Upgrade: Pick Random Book -> Random Chapter -> Random Verse from full DB
        const randomIndex = Math.floor(Math.random() * GOLDEN_VERSES.length);
        return GOLDEN_VERSES[randomIndex];
    },

    getAllBooks: () => BIBLE_BOOKS
};
