import React, { useState } from 'react';
import { Routes, Route } from 'react-router-dom';
import { UserApp } from './components/UserApp';
import { AdminPanel } from './components/AdminPanel';
import { mediaLibrary as initialMedia } from './data/verses';

function App() {
  const [mediaItems, setMediaItems] = useState(initialMedia);

  const handleAddMedia = (newItem) => {
    const entry = { id: Date.now(), ...newItem };
    setMediaItems(prev => [...prev, entry]);
  };

  return (
    <Routes>
      <Route path="/" element={<UserApp mediaLibrary={mediaItems} />} />
      <Route path="/admin" element={<AdminPanel mediaLibrary={mediaItems} onAddMedia={handleAddMedia} />} />
    </Routes>
  )
}

export default App;
