import React, { useState } from 'react';
import { Book, ChevronLeft, ChevronRight, Search } from 'lucide-react';
import { BibleEngine } from '../services/BibleEngine';

export function BibleReader() {
    // State: 'list' (Books), 'chapters' (Chapters of a book), 'reading' (Text)
    const [view, setView] = useState('books');
    const [selectedBook, setSelectedBook] = useState(null);
    const [selectedChapter, setSelectedChapter] = useState(1);
    // Simulating fetching text. In real app, this comes from JSON/SQLite
    const [chapterContent, setChapterContent] = useState([]);

    const handleBookSelect = (book) => {
        setSelectedBook(book);
        setView('chapters');
    };

    const handleChapterSelect = (chapter) => {
        setSelectedChapter(chapter);
        // Simulate fetching text for this chapter
        // In real app: BibleEngine.getChapter(book, chapter)
        const mockVerses = Array.from({ length: 20 }, (_, i) => ({
            num: i + 1,
            text: `Y sucedió que en aquel tiempo, versículo ${i + 1} del capítulo ${chapter} de ${selectedBook.name}... (Texto real aquí)`
        }));
        setChapterContent(mockVerses);
        setView('reading');
    };

    return (
        <div className="app-container" style={{ paddingTop: '1rem' }}>
            {/* Header */}
            <div style={{ display: 'flex', alignItems: 'center', marginBottom: '1rem', gap: '1rem' }}>
                {view !== 'books' && (
                    <button onClick={() => setView('books')} style={{ background: 'transparent', color: 'white' }}>
                        <ChevronLeft />
                    </button>
                )}
                <h2 style={{ fontSize: '1.2rem' }}>
                    {view === 'books' && "Santa Biblia"}
                    {view === 'chapters' && selectedBook?.name}
                    {view === 'reading' && `${selectedBook?.name} ${selectedChapter}`}
                </h2>
            </div>

            {/* BOOKS LIST */}
            {view === 'books' && (
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.5rem' }}>
                    {BibleEngine.getAllBooks().map((book) => (
                        <button
                            key={book.name}
                            onClick={() => handleBookSelect(book)}
                            className="glass-card"
                            style={{ padding: '1rem', textAlign: 'left', borderRadius: '12px' }}
                        >
                            <span style={{ fontWeight: 'bold' }}>{book.name}</span>
                        </button>
                    ))}
                </div>
            )}

            {/* CHAPTERS GRID */}
            {view === 'chapters' && (
                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(5, 1fr)', gap: '0.5rem' }}>
                    {Array.from({ length: selectedBook.chapters }, (_, i) => i + 1).map((chap) => (
                        <button
                            key={chap}
                            onClick={() => handleChapterSelect(chap)}
                            className="glass-card"
                            style={{ padding: '1rem', borderRadius: '8px', display: 'flex', justifyContent: 'center' }}
                        >
                            {chap}
                        </button>
                    ))}
                </div>
            )}

            {/* READING VIEW */}
            {view === 'reading' && (
                <div className="glass-card" style={{ height: '70vh', overflowY: 'scroll' }}>
                    {chapterContent.map((v) => (
                        <p key={v.num} style={{ marginBottom: '0.8rem', lineHeight: '1.6' }}>
                            <span style={{ color: 'var(--color-accent)', fontWeight: 'bold', marginRight: '5px' }}>{v.num}</span>
                            {v.text}
                        </p>
                    ))}
                </div>
            )}
        </div>
    );
}
