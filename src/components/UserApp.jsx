import React, { useState, useEffect } from 'react';
import { Play, BookOpen, Share2, Heart, Music, Video, PlusCircle, Home, Book } from 'lucide-react';
import { BibleReader } from './BibleReader';
import { BibleEngine } from '../services/BibleEngine';

export function UserApp({ mediaLibrary }) {
  const [currentTab, setCurrentTab] = useState('home'); // 'home' | 'bible'
  
  // HOME STATE
  const [currentVerse, setCurrentVerse] = useState(null);
  const [currentMedia, setCurrentMedia] = useState(null);
  const [showMedia, setShowMedia] = useState(false);
  const [loadingAd, setLoadingAd] = useState(false);

  useEffect(() => {
    // 🤖 AUTONOMOUS MODE: App picks content itself 🤖
    const autoVerse = BibleEngine.autoSelect();
    const autoMedia = mediaLibrary[Math.floor(Math.random() * mediaLibrary.length)];
    
    setCurrentVerse({ 
      text: autoVerse.text, 
      reference: autoVerse.ref,
    });
    setCurrentMedia(autoMedia);
  }, [mediaLibrary]);

  const handlePlayContent = () => {
    if (showMedia) {
      setShowMedia(false);
      return;
    }
    setLoadingAd(true);
    setTimeout(() => {
      setLoadingAd(false);
      setShowMedia(true);
    }, 3000); 
  };

  if (!currentVerse && currentTab === 'home') return <div className="app-container">Cargando Maná...</div>;

  return (
    <>
      <div className="divine-background"></div>
      
       {currentTab === 'bible' ? (
         <BibleReader />
       ) : (
         <div className="app-container">
            {/* Mobile Header */}
            <header style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '2rem' }}>
              <h1 style={{ fontSize: '1.5rem', fontWeight: 'bold' }}>Maná</h1>
              <div style={{ display: 'flex', gap: '1rem' }}>
                 <Heart size={24} color="var(--color-primary)" />
              </div>
            </header>

            {/* Main Content */}
            <main style={{ flex: 1, display: 'flex', flexDirection: 'column', justifyContent: 'center' }}>
              <div className="glass-card" style={{ textAlign: 'center' }}>
                <span style={{ 
                  display: 'inline-block', padding: '0.5rem 1rem', background: 'rgba(255,255,255,0.1)', 
                  borderRadius: '20px', fontSize: '0.8rem', marginBottom: '1rem', color: 'var(--color-accent)'
                }}>MENSAJE DE AHORA</span>
                
                <h2 style={{ fontSize: '1.8rem', marginBottom: '1.5rem', lineHeight: '1.4', fontWeight: '300' }}>
                  "{currentVerse.text}"
                </h2>
                
                <p style={{ fontSize: '1.1rem', color: 'var(--color-text-muted)', marginBottom: '2rem', fontWeight: 'bold' }}>
                  - {currentVerse.reference}
                </p>

                <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem', alignItems: 'center' }}>
                  <button onClick={handlePlayContent} style={{ background: 'rgba(255,255,255,0.1)', border: '1px solid rgba(255,255,255,0.3)', color: 'white', padding: '1rem 2rem', borderRadius: '30px', display: 'flex', alignItems: 'center', gap: '0.5rem', fontWeight: 'bold', width: '100%', justifyContent: 'center' }}>
                    {showMedia ? "Ocultar Video" : (loadingAd ? "Cargando Anuncio..." : "Ver Predicación")}
                  </button>

                  <a href={currentMedia?.url} target="_blank" rel="noopener noreferrer" style={{ background: '#FF0000', color: 'white', padding: '1rem 2rem', borderRadius: '30px', display: 'flex', alignItems: 'center', gap: '0.5rem', fontWeight: 'bold', textDecoration: 'none', width: '100%', justifyContent: 'center', boxShadow: '0 4px 15px rgba(255,0,0,0.3)' }}>
                    <Video size={20} /> Abrir en YouTube (Apóyanos)
                  </a>
                </div>
              </div>

              {loadingAd && (
                 <div className="glass-card" style={{ marginTop: '0.5rem', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: '2rem', background: 'black', border: '1px solid #FFD700' }}>
                    <p style={{color: '#FFD700', fontWeight: 'bold', marginBottom: '1rem'}}>ANUNCIO PATROCINADO</p>
                    <div style={{width: '30px', height: '30px', border: '3px solid #FFD700', borderTopColor: 'transparent', borderRadius: '50%', animation: 'spin 1s linear infinite'}}></div>
                    <p style={{color: 'white', marginTop: '1rem', fontSize: '0.8rem'}}>Apoya nuestro ministerio...</p>
                 </div>
              )}

              {showMedia && (
                <div className="glass-card" style={{ marginTop: '0.5rem', padding: '0', overflow: 'hidden' }}>
                   <div style={{ position: 'relative', paddingBottom: '56.25%', height: 0 }}>
                     <iframe src={currentMedia?.url} style={{ position: 'absolute', top: 0, left: 0, width: '100%', height: '100%' }} frameBorder="0" allow="autoplay; encrypted-media" allowFullScreen title="video" />
                   </div>
                </div>
              )}
            </main>

            {/* Ad Banner */}
            <div style={{ marginTop: 'auto', marginBottom: '1rem', background: 'rgba(0,0,0,0.5)', border: '1px dashed #475569', borderRadius: '8px', height: '50px', display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#64748b', fontSize: '0.7rem' }}>
              [ESPACIO PUBLICITARIO - ADMOB BANNER]
            </div>
         </div>
       )}

      {/* Bottom Nav */}
      <nav style={{ position: 'fixed', bottom: 0, left: 0, width: '100%', background: 'rgba(15, 23, 42, 0.95)', backdropFilter: 'blur(10px)', borderTop: '1px solid rgba(255,255,255,0.1)', display: 'flex', justifyContent: 'space-around', padding: '1rem', zIndex: 100 }}>
        <button onClick={() => setCurrentTab('home')} style={{ background: 'transparent', color: currentTab === 'home' ? 'var(--color-accent)' : 'var(--color-text-muted)', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: '5px' }}>
          <Home size={24} /> <span style={{ fontSize: '0.7rem' }}>Inicio</span>
        </button>
        <button onClick={() => setCurrentTab('bible')} style={{ background: 'transparent', color: currentTab === 'bible' ? 'var(--color-accent)' : 'var(--color-text-muted)', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: '5px' }}>
          <Book size={24} /> <span style={{ fontSize: '0.7rem' }}>Biblia</span>
        </button>
      </nav>
    </>
  );
}
