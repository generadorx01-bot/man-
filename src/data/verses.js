// Database of Texts
export const verses = [
    { id: 1, text: "Mía es la plata, y mío es el oro, dice Jehová de los ejércitos.", reference: "Hageo 2:8", tags: ["finanzas"] },
    { id: 2, text: "Porque yo sé los pensamientos que tengo acerca de vosotros...", reference: "Jeremías 29:11", tags: ["futuro"] },
    { id: 3, text: "El amor es sufrido, es benigno...", reference: "1 Corintios 13:4", tags: ["amor"] },
    { id: 4, text: "Todo lo puedo en Cristo que me fortalece.", reference: "Filipenses 4:13", tags: ["fuerza"] },
    { id: 5, text: "Jehová es mi pastor; nada me faltará.", reference: "Salmos 23:1", tags: ["confianza"] }
];

// Database of YOUR Content (Videos/Music)
// In Phase 1, these are picked randomly regardless of text tag
export const mediaLibrary = [
    {
        id: 101,
        type: "youtube",
        title: "Video Predicación 1 - Tu Canal",
        url: "https://www.youtube.com/embed/dQw4w9WgXcQ" // Replace with real ID
    },
    {
        id: 102,
        type: "youtube",
        title: "Música de Adoración - Tu Canal",
        url: "https://www.youtube.com/embed/dQw4w9WgXcQ"
    },
    {
        id: 103,
        type: "youtube",
        title: "Short de Fe - Tu Canal",
        url: "https://www.youtube.com/embed/dQw4w9WgXcQ"
    }
];
