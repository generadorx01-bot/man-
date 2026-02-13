import React, { useState, useEffect } from 'react';
import { Video, Music, LayoutDashboard, Users, Settings, LogOut, Trash2, Edit2, X, Check, Search, Radio, Star, Zap, Megaphone } from 'lucide-react';
import { Link } from 'react-router-dom';

export function AdminPanel() {
    const [newMedia, setNewMedia] = useState({
        title: '',
        type: 'youtube',
        url: '',
        is_premiere: false,
        cover_image: '',
        tags: '',
        channel_name: '',
        manual_priority: true
    });
    const [activeUploadMode, setActiveUploadMode] = useState('manual'); // 'manual' or 'database'

    const [mediaList, setMediaList] = useState([]);
    const [loading, setLoading] = useState(true);
    const [editingId, setEditingId] = useState(null);
    const [editForm, setEditForm] = useState({ title: '', url: '', cover_image: '' });
    const [activeTab, setActiveTab] = useState('all'); // 'all', 'youtube', 'spotify'
    const [activeView, setActiveView] = useState('dashboard'); // 'dashboard', 'users', 'ads'
    const [usersList, setUsersList] = useState([]);
    const [pendingAds, setPendingAds] = useState([]);
    const [searchQuery, setSearchQuery] = useState('');
    const [uploadingCover, setUploadingCover] = useState(false);

    // [NEW] Channels & News State
    const [channels, setChannels] = useState([]);
    const [newsList, setNewsList] = useState([]);
    const [newNews, setNewNews] = useState({ title: '', subtitle: '', description: '', video_url: '', action_url: '', image: null });
    const [showAdminAdForm, setShowAdminAdForm] = useState(false);
    const [adminAdForm, setAdminAdForm] = useState({ user_id: '', media_type: 'url', media_url: '', flyer: null, video: null });

    // Handle cover image upload
    const handleCoverUpload = async (file) => {
        if (!file) return;

        setUploadingCover(true);
        const formData = new FormData();
        formData.append('cover', file);

        try {
            const response = await fetch('http://localhost:3001/api/upload', {
                method: 'POST',
                body: formData
            });

            if (response.ok) {
                const data = await response.json();
                // Store the full URL for the cover image
                setNewMedia(prev => ({ ...prev, cover_image: `http://localhost:3001${data.url}` }));
            } else {
                alert('Error al subir imagen');
            }
        } catch (error) {
            console.error('Upload error:', error);
            alert('Error de conexión');
        } finally {
            setUploadingCover(false);
        }
    };

    useEffect(() => {
        fetchContent();
        fetchUsers();
        fetchPendingAds();
        fetchChannels();
        fetchNews();
    }, []);

    const fetchChannels = async () => {
        try {
            const res = await fetch('http://localhost:3001/api/channels');
            if (res.ok) setChannels((await res.json()).data);
        } catch (e) { console.error(e); }
    };

    const fetchNews = async () => {
        try {
            const res = await fetch('http://localhost:3001/api/news');
            if (res.ok) setNewsList((await res.json()).data);
        } catch (e) { console.error(e); }
    };

    const fetchPendingAds = async () => {
        try {
            const response = await fetch('http://localhost:3001/api/user-ads/pending');
            if (response.ok) {
                const data = await response.json();
                setPendingAds(data.data || []);
            }
        } catch (error) {
            console.error('Error fetching ads:', error);
        }
    };

    const handleAdAction = async (id, action, reason = '') => {
        try {
            const response = await fetch(`http://localhost:3001/api/user-ads/${id}/${action}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ reason })
            });

            if (response.ok) {
                // Remove from pending list
                setPendingAds(prev => prev.filter(ad => ad.id !== id));
                alert(`Anuncio ${action === 'approve' ? 'aprobado' : 'rechazado'}`);
            } else {
                alert('Error al procesar solicitud');
            }
        } catch (error) {
            console.error(error);
            alert('Error de conexión');
        }
    };

    const fetchUsers = async () => {
        try {
            const response = await fetch('http://localhost:3001/api/users');
            if (response.ok) {
                const data = await response.json();
                setUsersList(data.data || []);
            }
        } catch (error) {
            console.error('Error fetching users:', error);
        }
    };

    const fetchContent = async () => {
        try {
            const response = await fetch('http://localhost:3001/api/content');
            if (response.ok) {
                const data = await response.json();
                setMediaList(data.data || []);
            }
        } catch (error) {
            console.error('Error cargando contenido:', error);
        } finally {
            setLoading(false);
        }
    };

    const handleSubmit = async (e) => {
        e.preventDefault();
        if (!newMedia.url || !newMedia.title) return;

        try {
            const response = await fetch('http://localhost:3001/api/content', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    title: newMedia.title,
                    type: newMedia.type,
                    url: newMedia.url,
                    is_premiere: newMedia.is_premiere,
                    cover_image: newMedia.cover_image,
                    tags: newMedia.tags,
                    channel_name: newMedia.channel_name,
                    manual_priority: activeUploadMode === 'manual',
                    duration_days: newMedia.duration_days
                })
            });

            if (response.ok) {
                const savedItem = await response.json();
                setMediaList(prev => [savedItem.data, ...prev]);
                alert('¡Contenido guardado!');
                setNewMedia({
                    title: '',
                    type: newMedia.type,
                    url: '',
                    is_premiere: false,
                    cover_image: '',
                    tags: '',
                    channel_name: '',
                    manual_priority: activeUploadMode === 'manual'
                });
            } else {
                alert('Error al guardar.');
            }
        } catch (error) {
            console.error(error);
            alert('Error de conexión con Backend');
        }
    };

    const handleDelete = async (id) => {
        if (!window.confirm('¿Seguro que quieres borrar este contenido?')) return;

        try {
            const response = await fetch(`http://localhost:3001/api/content/${id}`, {
                method: 'DELETE'
            });

            if (response.ok) {
                setMediaList(prev => prev.filter(item => item.id !== id));
            } else {
                alert('Error al borrar');
            }
        } catch (error) {
            console.error(error);
            alert('Error de conexión');
        }
    };

    const startEdit = (item) => {
        setEditingId(item.id);
        setEditForm({ title: item.title, url: item.url, is_premiere: item.is_premiere || false, cover_image: item.cover_image || '' });
    };

    const cancelEdit = () => {
        setEditingId(null);
        setEditForm({ title: '', url: '', is_premiere: false, cover_image: '' });
    };

    const handleUpdate = async (id) => {
        try {
            const response = await fetch(`http://localhost:3001/api/content/${id}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(editForm)
            });

            if (response.ok) {
                const updated = await response.json();
                setMediaList(prev => prev.map(item => item.id === id ? updated.data : item));
                setEditingId(null);
            } else {
                alert('Error al actualizar');
            }
        } catch (error) {
            console.error(error);
            alert('Error de conexión');
        }
    };

    // Filter media by tab and search
    const filteredMedia = mediaList.filter(item => {
        const matchesTab = activeTab === 'all' || item.type === activeTab;
        const matchesSearch = item.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
            item.url.toLowerCase().includes(searchQuery.toLowerCase());
        return matchesTab && matchesSearch;
    });

    const youtubeCount = mediaList.filter(i => i.type === 'youtube').length;
    const spotifyCount = mediaList.filter(i => i.type === 'spotify').length;
    const messageCount = mediaList.filter(i => i.type === 'message').length;

    const renderUsersView = () => (
        <div>
            <div style={{ display: 'flex', gap: '1rem', marginBottom: '1.5rem' }}>
                <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px', flex: 1, border: '1px solid #334155' }}>
                    <h3 style={{ color: '#94a3b8', fontSize: '0.9rem', marginBottom: '0.5rem' }}>Total Registrados</h3>
                    <p style={{ fontSize: '2rem', fontWeight: 'bold', color: 'white' }}>{usersList.length}</p>
                </div>
                <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px', flex: 1, border: '1px solid #334155' }}>
                    <h3 style={{ color: '#94a3b8', fontSize: '0.9rem', marginBottom: '0.5rem' }}>Usuarios Activos</h3>
                    <p style={{ fontSize: '2rem', fontWeight: 'bold', color: '#22c55e' }}>{usersList.length}</p>
                </div>
            </div>

            <h1 style={{ marginBottom: '1.5rem' }}>Lista de Usuarios</h1>
            <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px' }}>
                <table style={{ width: '100%', borderCollapse: 'collapse', color: 'white' }}>
                    <thead>
                        <tr style={{ borderBottom: '1px solid #334155', textAlign: 'left' }}>
                            <th style={{ padding: '1rem' }}>ID</th>
                            <th style={{ padding: '1rem' }}>Nombre</th>
                            <th style={{ padding: '1rem' }}>Email</th>
                            <th style={{ padding: '1rem' }}>Rol</th>
                            <th style={{ padding: '1rem' }}>Fecha Registro</th>
                        </tr>
                    </thead>
                    <tbody>
                        {usersList.length === 0 ? (
                            <tr><td colSpan="5" style={{ padding: '2rem', textAlign: 'center', color: '#94a3b8' }}>No hay usuarios registrados.</td></tr>
                        ) : (
                            usersList.map(user => (
                                <tr key={user.id} style={{ borderBottom: '1px solid #1e293b' }}>
                                    <td style={{ padding: '1rem', color: '#64748b' }}>#{user.id}</td>
                                    <td style={{ padding: '1rem', fontWeight: 'bold' }}>{user.name}</td>
                                    <td style={{ padding: '1rem', color: '#94a3b8' }}>{user.email}</td>
                                    <td style={{ padding: '1rem' }}>
                                        <span style={{
                                            background: user.role === 'admin' ? '#fcd34d' : '#334155',
                                            color: user.role === 'admin' ? 'black' : 'white',
                                            padding: '0.25rem 0.5rem', borderRadius: '4px', fontSize: '0.8rem', fontWeight: 'bold'
                                        }}>
                                            {user.role.toUpperCase()}
                                        </span>
                                    </td>
                                    <td style={{ padding: '1rem', color: '#64748b', fontSize: '0.9rem' }}>
                                        {new Date(user.created_at).toLocaleDateString()}
                                    </td>
                                </tr>
                            ))
                        )}
                    </tbody>
                </table>
            </div>
        </div>
    );



    const handleChannelUpdate = async (id, url, isActive) => {
        try {
            const res = await fetch(`http://localhost:3001/api/channels/${id}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ url, is_active: isActive })
            });
            if (res.ok) {
                alert('Canal actualizado');
                fetchChannels();
            }
        } catch (e) { alert('Error actualizando canal'); }
    };

    const handleNewsSubmit = async (e) => {
        e.preventDefault();
        const formData = new FormData();
        formData.append('title', newNews.title);
        formData.append('subtitle', newNews.subtitle);
        formData.append('description', newNews.description);
        formData.append('video_url', newNews.video_url);
        formData.append('action_url', newNews.action_url);
        if (newNews.image) formData.append('image', newNews.image);

        try {
            const res = await fetch('http://localhost:3001/api/news', { method: 'POST', body: formData });
            if (res.ok) {
                alert('Noticia creada');
                setNewNews({ title: '', subtitle: '', description: '', video_url: '', action_url: '', image: null });
                fetchNews();
            }
        } catch (e) { alert('Error creando noticia'); }
    };

    const deleteNews = async (id) => {
        if (!confirm('Borrar noticia?')) return;
        await fetch(`http://localhost:3001/api/news/${id}`, { method: 'DELETE' });
        fetchNews();
    };

    const handleAdminAdSubmit = async (e) => {
        e.preventDefault();
        const formData = new FormData();
        formData.append('media_type', adminAdForm.media_type);
        formData.append('media_url', adminAdForm.media_url);
        if (adminAdForm.flyer) formData.append('flyer', adminAdForm.flyer);
        if (adminAdForm.video) formData.append('video', adminAdForm.video);

        try {
            const res = await fetch('http://localhost:3001/api/user-ads/admin', { method: 'POST', body: formData });
            if (res.ok) {
                alert('Anuncio creado y aprobado');
                setShowAdminAdForm(false);
                fetchPendingAds();
            } else {
                alert('Error creando anuncio');
            }
        } catch (e) { alert('Error de conexión'); }
    };

    const renderChannelsNewsView = () => (
        <div>
            <h1 style={{ marginBottom: '1.5rem' }}>Canales Externos</h1>
            <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px', marginBottom: '2rem' }}>
                <div style={{ display: 'grid', gap: '1rem' }}>
                    {channels.map(ch => (
                        <div key={ch.id} style={{ display: 'flex', gap: '1rem', alignItems: 'center', background: '#0f172a', padding: '1rem', borderRadius: '8px' }}>
                            <span style={{ width: '100px', fontWeight: 'bold' }}>{ch.label}</span>
                            <input
                                type="text"
                                defaultValue={ch.url}
                                onBlur={(e) => handleChannelUpdate(ch.id, e.target.value, ch.is_active)}
                                style={{ flex: 1, padding: '0.5rem', borderRadius: '4px', background: '#1e293b', border: '1px solid #334155', color: 'white' }}
                            />
                            <label style={{ display: 'flex', alignItems: 'center', gap: '5px' }}>
                                <input
                                    type="checkbox"
                                    defaultChecked={ch.is_active}
                                    onChange={(e) => handleChannelUpdate(ch.id, ch.url, e.target.checked)}
                                /> Activo
                            </label>
                        </div>
                    ))}
                </div>
            </div>

            <h1 style={{ marginBottom: '1.5rem' }}>Noticias</h1>
            <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px' }}>
                <form onSubmit={handleNewsSubmit} style={{ display: 'flex', gap: '1rem', flexWrap: 'wrap', marginBottom: '2rem', borderBottom: '1px solid #334155', paddingBottom: '2rem' }}>
                    <input type="text" placeholder="Título" value={newNews.title} onChange={e => setNewNews({ ...newNews, title: e.target.value })} required style={{ flex: '1 1 300px', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }} />
                    <input type="text" placeholder="Subtítulo" value={newNews.subtitle} onChange={e => setNewNews({ ...newNews, subtitle: e.target.value })} style={{ flex: '1 1 300px', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }} />
                    <textarea placeholder="Descripción" value={newNews.description} onChange={e => setNewNews({ ...newNews, description: e.target.value })} style={{ flex: '1 1 100%', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }} />
                    <input type="text" placeholder="Video URL (Opcional)" value={newNews.video_url} onChange={e => setNewNews({ ...newNews, video_url: e.target.value })} style={{ flex: '1 1 300px', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }} />
                    <input type="text" placeholder="Link Botón (Opcional)" value={newNews.action_url} onChange={e => setNewNews({ ...newNews, action_url: e.target.value })} style={{ flex: '1 1 300px', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }} />
                    <div style={{ flex: '1 1 100%' }}>
                        <label>Imagen Noticia: </label>
                        <input type="file" onChange={e => setNewNews({ ...newNews, image: e.target.files[0] })} />
                    </div>
                    <button type="submit" style={{ padding: '0.75rem 2rem', background: '#fcd34d', color: 'black', fontWeight: 'bold', border: 'none', borderRadius: '8px', cursor: 'pointer' }}>Publicar Noticia</button>
                </form>

                <div style={{ display: 'grid', gap: '1rem' }}>
                    {newsList.map(n => (
                        <div key={n.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', background: '#0f172a', padding: '1rem', borderRadius: '8px' }}>
                            <div>
                                <h3 style={{ margin: 0 }}>{n.title}</h3>
                                <p style={{ margin: 0, color: '#94a3b8', fontSize: '0.9rem' }}>{n.subtitle}</p>
                            </div>
                            <button onClick={() => deleteNews(n.id)} style={{ padding: '0.5rem', background: '#ef4444', color: 'white', border: 'none', borderRadius: '4px', cursor: 'pointer' }}><Trash2 size={16} /></button>
                        </div>
                    ))}
                </div>
            </div>
        </div>
    );

    const renderAdsView = () => (
        <div>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.5rem' }}>
                <h1 style={{ margin: 0 }}>Anuncios</h1>
                <button onClick={() => setShowAdminAdForm(!showAdminAdForm)} style={{ padding: '0.75rem 1.5rem', background: '#3b82f6', color: 'white', fontWeight: 'bold', border: 'none', borderRadius: '8px', cursor: 'pointer' }}>
                    {showAdminAdForm ? 'Cancelar' : '+ Crear Anuncio Admin'}
                </button>
            </div>

            {showAdminAdForm && (
                <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px', marginBottom: '2rem', border: '1px solid #3b82f6' }}>
                    <h3 style={{ color: 'white', marginBottom: '1rem' }}>Nuevo Anuncio (Admin)</h3>
                    <form onSubmit={handleAdminAdSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
                        <select onChange={e => setAdminAdForm({ ...adminAdForm, media_type: e.target.value })} style={{ padding: '0.75rem', borderRadius: '8px', background: '#0f172a', color: 'white', border: '1px solid #334155' }}>
                            <option value="url">Flyer + URL</option>
                            <option value="video">Video</option>
                        </select>
                        {adminAdForm.media_type === 'url' && (
                            <input type="text" placeholder="URL de Destino" onChange={e => setAdminAdForm({ ...adminAdForm, media_url: e.target.value })} style={{ padding: '0.75rem', borderRadius: '8px', background: '#0f172a', color: 'white', border: '1px solid #334155' }} />
                        )}
                        <div>
                            <label>Flyer (Imagen): </label>
                            <input type="file" required onChange={e => setAdminAdForm({ ...adminAdForm, flyer: e.target.files[0] })} />
                        </div>
                        {adminAdForm.media_type === 'video' && (
                            <div>
                                <label>Video (MP4): </label>
                                <input type="file" onChange={e => setAdminAdForm({ ...adminAdForm, video: e.target.files[0] })} />
                            </div>
                        )}
                        <button type="submit" style={{ padding: '1rem', background: '#22c55e', color: 'white', fontWeight: 'bold', border: 'none', borderRadius: '8px', cursor: 'pointer' }}>Crear y Aprobar</button>
                    </form>
                </div>
            )}

            <h2 style={{ marginBottom: '1rem', color: '#94a3b8' }}>Pendientes de Aprobación</h2>
            <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px' }}>
                {pendingAds.length === 0 ? (
                    <p style={{ color: '#94a3b8', textAlign: 'center', padding: '2rem' }}>No hay anuncios pendientes.</p>
                ) : (
                    <div style={{ display: 'grid', gap: '1rem', gridTemplateColumns: 'repeat(auto-fill, minmax(300px, 1fr))' }}>
                        {pendingAds.map(ad => (
                            <div key={ad.id} style={{ background: '#0f172a', padding: '1rem', borderRadius: '8px', border: '1px solid #334155' }}>
                                {/* Flyer Preview */}
                                {ad.flyer_url && (
                                    <img
                                        src={`http://localhost:3001${ad.flyer_url}`}
                                        alt="Flyer"
                                        style={{ width: '100%', height: '200px', objectFit: 'cover', borderRadius: '8px', marginBottom: '1rem' }}
                                    />
                                )}

                                <div style={{ marginBottom: '0.5rem' }}>
                                    <span style={{ background: '#fcd34d', color: 'black', padding: '0.25rem 0.5rem', borderRadius: '4px', fontSize: '0.75rem', fontWeight: 'bold' }}>
                                        {ad.media_type === 'url' ? '🔗 FLYER + URL' : '🎥 VIDEO'}
                                    </span>
                                </div>

                                <p style={{ fontSize: '0.9rem', color: '#94a3b8', marginBottom: '0.5rem' }}>
                                    <strong>Usuario:</strong> {ad.user_name} ({ad.user_email})
                                </p>

                                {ad.media_type === 'url' && ad.media_url && (
                                    <p style={{ fontSize: '0.9rem', color: '#94a3b8', marginBottom: '1rem' }}>
                                        <strong>URL:</strong> <a href={ad.media_url} target="_blank" rel="noopener noreferrer" style={{ color: '#3b82f6', textDecoration: 'none' }}>{ad.media_url}</a>
                                    </p>
                                )}

                                {ad.media_type === 'video' && ad.media_url && (
                                    <p style={{ fontSize: '0.9rem', color: '#94a3b8', marginBottom: '1rem' }}>
                                        <strong>Video:</strong> <a href={`http://localhost:3001${ad.media_url}`} target="_blank" rel="noopener noreferrer" style={{ color: '#3b82f6', textDecoration: 'none' }}>Ver Video</a>
                                    </p>
                                )}

                                <p style={{ fontSize: '0.85rem', color: '#64748b', marginBottom: '1rem' }}>
                                    Solicitado: {new Date(ad.created_at).toLocaleString()}
                                </p>

                                <div style={{ display: 'flex', gap: '0.5rem' }}>
                                    <button
                                        onClick={() => handleAdAction(ad.id, 'approve')}
                                        style={{ flex: 1, background: '#22c55e', color: 'white', padding: '0.75rem', borderRadius: '8px', border: 'none', cursor: 'pointer', fontWeight: 'bold' }}
                                    >
                                        ✓ Aprobar
                                    </button>
                                    <button
                                        onClick={() => {
                                            const reason = prompt('Razón para rechazar:');
                                            if (reason) handleAdAction(ad.id, 'reject', reason);
                                        }}
                                        style={{ flex: 1, background: '#ef4444', color: 'white', padding: '0.75rem', borderRadius: '8px', border: 'none', cursor: 'pointer', fontWeight: 'bold' }}
                                    >
                                        ✗ Rechazar
                                    </button>
                                </div>
                            </div>
                        ))}
                    </div>
                )}
            </div>
        </div>
    );

    return (
        <div style={{ display: 'flex', height: '100vh', background: '#0f172a', color: 'white' }}>
            {/* Sidebar */}
            <aside style={{ width: '250px', background: '#1e293b', padding: '2rem', display: 'flex', flexDirection: 'column' }}>
                <h2 style={{ fontSize: '1.5rem', fontWeight: 'bold', marginBottom: '3rem', color: '#fcd34d' }}>Maná Panel</h2>

                <nav style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
                    <button
                        onClick={() => setActiveView('dashboard')}
                        style={{
                            background: activeView === 'dashboard' ? 'rgba(255,255,255,0.1)' : 'transparent',
                            border: 'none',
                            color: activeView === 'dashboard' ? 'white' : '#94a3b8',
                            padding: '1rem',
                            borderRadius: '8px',
                            display: 'flex', alignItems: 'center', gap: '10px', cursor: 'pointer'
                        }}>
                        <LayoutDashboard size={20} /> Dashboard
                    </button>
                    <button
                        onClick={() => setActiveView('users')}
                        style={{
                            background: activeView === 'users' ? 'rgba(255,255,255,0.1)' : 'transparent',
                            border: 'none',
                            color: activeView === 'users' ? 'white' : '#94a3b8',
                            padding: '1rem',
                            borderRadius: '8px',
                            display: 'flex', alignItems: 'center', gap: '10px', cursor: 'pointer'
                        }}>
                        <Users size={20} /> Usuarios
                    </button>
                    <button
                        onClick={() => setActiveView('channels_news')}
                        style={{
                            background: activeView === 'channels_news' ? 'rgba(255,255,255,0.1)' : 'transparent',
                            border: 'none',
                            color: activeView === 'channels_news' ? 'white' : '#94a3b8',
                            padding: '1rem',
                            borderRadius: '8px',
                            display: 'flex', alignItems: 'center', gap: '10px', cursor: 'pointer'
                        }}>
                        <Megaphone size={20} /> Canales y Noticias
                    </button>
                    <button
                        onClick={() => setActiveView('ads')}
                        style={{
                            background: activeView === 'ads' ? 'rgba(255,255,255,0.1)' : 'transparent',
                            border: 'none',
                            color: activeView === 'ads' ? 'white' : '#94a3b8',
                            padding: '1rem',
                            borderRadius: '8px',
                            display: 'flex', alignItems: 'center', gap: '10px', cursor: 'pointer'
                        }}>
                        <Megaphone size={20} /> Anuncios
                        {pendingAds.length > 0 && <span style={{ background: '#fcd34d', color: 'black', fontSize: '0.7rem', padding: '2px 6px', borderRadius: '10px' }}>{pendingAds.length}</span>}
                    </button>
                    <button style={{ background: 'transparent', border: 'none', color: '#94a3b8', padding: '1rem', borderRadius: '8px', display: 'flex', alignItems: 'center', gap: '10px', cursor: 'pointer' }}>
                        <Settings size={20} /> Configuración
                    </button>
                </nav>

                <div style={{ marginTop: 'auto' }}>
                    <Link to="/" style={{ textDecoration: 'none', color: '#ef4444', display: 'flex', alignItems: 'center', gap: '10px' }}>
                        <LogOut size={20} /> Salir
                    </Link>
                </div>
            </aside>

            {/* Main Content */}
            <main style={{ flex: 1, padding: '2rem', overflowY: 'auto' }}>
                {activeView === 'dashboard' ? (
                    <>
                        <h1 style={{ marginBottom: '1.5rem' }}>Gestión de Contenido</h1>

                        {/* TABS FOR UPLOAD MODE */}
                        <div style={{ display: 'flex', gap: '1rem', marginBottom: '1.5rem' }}>
                            <button
                                onClick={() => setActiveUploadMode('manual')}
                                style={{
                                    flex: 1, padding: '1rem', borderRadius: '12px', cursor: 'pointer', border: '1px solid #334155', fontWeight: 'bold', fontSize: '1rem',
                                    background: activeUploadMode === 'manual' ? '#fcd34d' : '#1e293b',
                                    color: activeUploadMode === 'manual' ? '#0f172a' : '#94a3b8'
                                }}
                            >
                                🚀 SUBIDA MANUAL (Destaque)
                            </button>
                            <button
                                onClick={() => setActiveUploadMode('database')}
                                style={{
                                    flex: 1, padding: '1rem', borderRadius: '12px', cursor: 'pointer', border: '1px solid #334155', fontWeight: 'bold', fontSize: '1rem',
                                    background: activeUploadMode === 'database' ? '#3b82f6' : '#1e293b',
                                    color: activeUploadMode === 'database' ? 'white' : '#94a3b8'
                                }}
                            >
                                📚 CARGA BASE DE DATOS (Relleno)
                            </button>
                        </div>

                        {/* Add New Content Form */}
                        <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px', marginBottom: '2rem', borderTop: `4px solid ${activeUploadMode === 'manual' ? '#fcd34d' : '#3b82f6'}` }}>
                            <h3 style={{ marginBottom: '1rem', color: 'white' }}>
                                {activeUploadMode === 'manual' ? 'Agregar Contenido Destacado' : 'Agregar Contenido a la Base de Datos'}
                            </h3>
                            <form onSubmit={handleSubmit} style={{ display: 'flex', gap: '1rem', flexWrap: 'wrap', alignItems: 'flex-end' }}>

                                {/* URL Field */}
                                <div style={{ flex: '2', minWidth: '300px' }}>
                                    <label style={{ display: 'block', marginBottom: '0.5rem', fontSize: '0.85rem', color: '#94a3b8' }}>URL</label>
                                    <input
                                        type="url"
                                        value={newMedia.url}
                                        onChange={(e) => setNewMedia({ ...newMedia, url: e.target.value })}
                                        placeholder={newMedia.type === 'message' ? 'https://...' : 'https://...'}
                                        style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }}
                                        required
                                    />
                                </div>

                                {/* Title */}
                                <div style={{ flex: '1', minWidth: '200px' }}>
                                    <label style={{ display: 'block', marginBottom: '0.5rem', fontSize: '0.85rem', color: '#94a3b8' }}>Título</label>
                                    <input
                                        type="text"
                                        value={newMedia.title}
                                        onChange={(e) => setNewMedia({ ...newMedia, title: e.target.value })}
                                        placeholder="Título del contenido..."
                                        style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }}
                                        required
                                    />
                                </div>

                                {/* Platform */}
                                <div style={{ width: '150px' }}>
                                    <label style={{ display: 'block', marginBottom: '0.5rem', fontSize: '0.85rem', color: '#94a3b8' }}>Plataforma</label>
                                    <select
                                        value={newMedia.type}
                                        onChange={(e) => setNewMedia({ ...newMedia, type: e.target.value })}
                                        style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }}
                                    >
                                        <option value="youtube">YouTube</option>
                                        <option value="spotify">Spotify</option>
                                        <option value="message">Mensaje del Señor</option>
                                    </select>
                                </div>

                                {/* TAGS (Only for Database Mode) */}
                                {activeUploadMode === 'database' && (
                                    <div style={{ flex: '100%', marginTop: '0.5rem' }}>
                                        <label style={{ display: 'block', marginBottom: '0.5rem', fontSize: '0.85rem', color: '#3b82f6', fontWeight: 'bold' }}>
                                            Etiquetas / Palabras Clave (Separadas por comas)
                                        </label>
                                        <input
                                            type="text"
                                            value={newMedia.tags}
                                            onChange={(e) => setNewMedia({ ...newMedia, tags: e.target.value })}
                                            placeholder="Ej: génesis, creación, amor, juan 3:16"
                                            style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #3b82f6', color: 'white' }}
                                            required
                                        />
                                        <p style={{ fontSize: '0.75rem', color: '#94a3b8', marginTop: '4px' }}>
                                            * El sistema usará estas etiquetas para mostrar el video cuando coincida con el versículo.
                                        </p>
                                    </div>
                                )}

                                {/* PREMIERE (Only for Manual Mode) */}
                                {activeUploadMode === 'manual' && (
                                    <div style={{ display: 'flex', marginBottom: '10px', flexDirection: 'column', alignItems: 'flex-start' }}>
                                        <label style={{ display: 'flex', alignItems: 'center', cursor: 'pointer', gap: '8px', color: '#fcd34d', fontWeight: 'bold' }}>
                                            <input
                                                type="checkbox"
                                                checked={newMedia.is_premiere}
                                                onChange={(e) => setNewMedia({ ...newMedia, is_premiere: e.target.checked })}
                                                style={{ width: '20px', height: '20px', accentColor: '#fcd34d' }}
                                            />
                                            ¡Es Estreno!
                                        </label>
                                        {newMedia.is_premiere && (
                                            <div style={{ marginTop: '0.5rem', display: 'flex', flexDirection: 'column', gap: '0.5rem' }}>
                                                <label style={{ color: '#94a3b8', fontSize: '12px' }}>
                                                    Duración del Estreno
                                                </label>
                                                <select
                                                    onChange={(e) => setNewMedia({ ...newMedia, duration_days: e.target.value })}
                                                    style={{ padding: '0.5rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #fcd34d', color: 'white' }}
                                                >
                                                    <option value="5">5 Días</option>
                                                    <option value="7">7 Días</option>
                                                </select>

                                                <label style={{ color: '#94a3b8', fontSize: '12px' }}>
                                                    Portada (JPG/PNG, máx 2MB, recomendado: 600x800px)
                                                </label>
                                                <input
                                                    type="file"
                                                    accept="image/jpeg,image/png"
                                                    onChange={(e) => handleCoverUpload(e.target.files[0])}
                                                    disabled={uploadingCover}
                                                    style={{ padding: '0.5rem', borderRadius: '8px', background: '#0f172a', border: '1px solid #fcd34d', color: '#fcd34d' }}
                                                />
                                                {uploadingCover && <span style={{ color: '#fcd34d' }}>Subiendo...</span>}
                                                {newMedia.cover_image && (
                                                    <div style={{ position: 'relative', width: '120px' }}>
                                                        <img
                                                            src={newMedia.cover_image}
                                                            alt="Preview"
                                                            style={{ width: '120px', height: '160px', objectFit: 'cover', borderRadius: '8px', border: '2px solid #fcd34d' }}
                                                        />
                                                        <button
                                                            type="button"
                                                            onClick={() => setNewMedia(prev => ({ ...prev, cover_image: '' }))}
                                                            style={{ position: 'absolute', top: '-8px', right: '-8px', background: '#ef4444', border: 'none', borderRadius: '50%', width: '24px', height: '24px', cursor: 'pointer', color: 'white', fontWeight: 'bold' }}
                                                        >
                                                            &times;
                                                        </button>
                                                    </div>
                                                )}
                                            </div>
                                        )}
                                    </div>
                                )}

                                <button type="submit" style={{
                                    background: activeUploadMode === 'manual' ? '#fcd34d' : '#3b82f6',
                                    color: activeUploadMode === 'manual' ? '#0f172a' : 'white',
                                    padding: '0.75rem 2rem', borderRadius: '8px', fontWeight: 'bold', border: 'none', cursor: 'pointer', height: '44px', marginLeft: 'auto'
                                }}>
                                    {activeUploadMode === 'manual' ? 'PUBLICAR AHORA' : 'GUARDAR EN BASE DE DATOS'}
                                </button>
                            </form>
                        </div>

                        {/* Library Section ... */}
                        <div style={{ background: '#1e293b', padding: '1.5rem', borderRadius: '16px' }}>
                            {/* Tabs and Search ... */}
                            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.5rem', flexWrap: 'wrap', gap: '1rem' }}>
                                <div style={{ display: 'flex', gap: '0.5rem' }}>
                                    <button onClick={() => setActiveTab('all')} style={{ background: activeTab === 'all' ? '#fcd34d' : 'transparent', color: activeTab === 'all' ? '#0f172a' : '#94a3b8', border: '1px solid #334155', padding: '0.5rem 1rem', borderRadius: '8px', cursor: 'pointer', fontWeight: activeTab === 'all' ? 'bold' : 'normal' }}>
                                        Todos ({mediaList.length})
                                    </button>
                                    <button onClick={() => setActiveTab('youtube')} style={{ background: activeTab === 'youtube' ? '#ef4444' : 'transparent', color: activeTab === 'youtube' ? 'white' : '#94a3b8', border: '1px solid #334155', padding: '0.5rem 1rem', borderRadius: '8px', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: '6px' }}>
                                        <Video size={16} /> YouTube ({youtubeCount})
                                    </button>
                                    <button onClick={() => setActiveTab('spotify')} style={{ background: activeTab === 'spotify' ? '#1db954' : 'transparent', color: activeTab === 'spotify' ? 'white' : '#94a3b8', border: '1px solid #334155', padding: '0.5rem 1rem', borderRadius: '8px', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: '6px' }}>
                                        <Music size={16} /> Spotify ({spotifyCount})
                                    </button>
                                    <button onClick={() => setActiveTab('message')} style={{ background: activeTab === 'message' ? '#3b82f6' : 'transparent', color: activeTab === 'message' ? 'white' : '#94a3b8', border: '1px solid #334155', padding: '0.5rem 1rem', borderRadius: '8px', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: '6px' }}>
                                        <Radio size={16} /> Mensaje ({messageCount})
                                    </button>
                                </div>
                                <div style={{ position: 'relative', width: '250px' }}>
                                    <Search size={18} style={{ position: 'absolute', left: '10px', top: '50%', transform: 'translateY(-50%)', color: '#64748b' }} />
                                    <input type="text" placeholder="Buscar..." value={searchQuery} onChange={(e) => setSearchQuery(e.target.value)} style={{ width: '100%', padding: '0.5rem 0.5rem 0.5rem 35px', borderRadius: '8px', background: '#0f172a', border: '1px solid #334155', color: 'white' }} />
                                </div>
                            </div>

                            {/* List ... */}
                            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', maxHeight: '400px', overflowY: 'auto' }}>
                                {loading ? (<p style={{ color: '#94a3b8', textAlign: 'center', padding: '2rem' }}>Cargando...</p>) : filteredMedia.length === 0 ? (<p style={{ color: '#94a3b8', textAlign: 'center', padding: '2rem' }}>{searchQuery ? 'No se encontraron resultados.' : 'No hay contenido en esta categoría.'}</p>) : (
                                    filteredMedia.map(item => (
                                        <div key={item.id} style={{ padding: '1rem', background: '#0f172a', borderRadius: '8px', borderLeft: `4px solid ${item.type === 'youtube' ? '#ef4444' : item.type === 'spotify' ? '#1db954' : '#3b82f6'}` }}>
                                            {editingId === item.id ? (
                                                <div style={{ display: 'flex', flexDirection: 'column', gap: '0.5rem' }}>
                                                    <input type="text" value={editForm.title} onChange={(e) => setEditForm({ ...editForm, title: e.target.value })} style={{ padding: '0.5rem', borderRadius: '4px', background: '#1e293b', border: '1px solid #334155', color: 'white' }} />
                                                    <input type="text" value={editForm.url} onChange={(e) => setEditForm({ ...editForm, url: e.target.value })} style={{ padding: '0.5rem', borderRadius: '4px', background: '#1e293b', border: '1px solid #334155', color: 'white' }} />
                                                    <label style={{ display: 'flex', alignItems: 'center', gap: '8px', color: '#fcd34d', fontWeight: 'bold', cursor: 'pointer' }}>
                                                        <input
                                                            type="checkbox"
                                                            checked={editForm.is_premiere || false}
                                                            onChange={(e) => setEditForm({ ...editForm, is_premiere: e.target.checked })}
                                                            style={{ width: '18px', height: '18px', accentColor: '#fcd34d' }}
                                                        />
                                                        ¡Es Estreno!
                                                    </label>
                                                    {editForm.is_premiere && (
                                                        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.25rem' }}>
                                                            <label style={{ color: '#fcd34d', fontSize: '11px' }}>Portada (600x800px, JPG/PNG, max 2MB)</label>
                                                            <input
                                                                type="file"
                                                                accept="image/jpeg,image/png"
                                                                onChange={async (e) => {
                                                                    const file = e.target.files[0];
                                                                    if (!file) return;
                                                                    const formData = new FormData();
                                                                    formData.append('cover', file);
                                                                    try {
                                                                        const resp = await fetch('http://localhost:3001/api/upload', { method: 'POST', body: formData });
                                                                        if (resp.ok) {
                                                                            const data = await resp.json();
                                                                            setEditForm(prev => ({ ...prev, cover_image: `http://localhost:3001${data.url}` }));
                                                                        }
                                                                    } catch (err) { console.error(err); }
                                                                }}
                                                                style={{ padding: '0.25rem', borderRadius: '4px', background: '#1e293b', border: '1px solid #fcd34d', color: '#fcd34d', fontSize: '12px' }}
                                                            />
                                                            {editForm.cover_image && (
                                                                <img src={editForm.cover_image} alt="Cover" style={{ width: '60px', height: '80px', objectFit: 'cover', borderRadius: '4px' }} />
                                                            )}
                                                        </div>
                                                    )}
                                                    <div style={{ display: 'flex', gap: '0.5rem' }}>
                                                        <button onClick={() => handleUpdate(item.id)} style={{ background: '#22c55e', border: 'none', color: 'white', padding: '0.5rem 1rem', borderRadius: '4px', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: '4px' }}><Check size={16} /> Guardar</button>
                                                        <button onClick={cancelEdit} style={{ background: '#64748b', border: 'none', color: 'white', padding: '0.5rem 1rem', borderRadius: '4px', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: '4px' }}><X size={16} /> Cancelar</button>
                                                    </div>
                                                </div>
                                            ) : (
                                                <div style={{ display: 'flex', alignItems: 'center', gap: '1rem' }}>
                                                    {item.is_premiere && (
                                                        <span style={{ background: '#fcd34d', color: 'black', fontSize: '0.7rem', padding: '2px 6px', borderRadius: '4px', fontWeight: 'bold', display: 'flex', gap: '4px', alignItems: 'center' }}>
                                                            <Zap size={12} /> ESTRENO
                                                        </span>
                                                    )}
                                                    {item.type === 'youtube' ? <Video size={20} color="#ef4444" /> :
                                                        item.type === 'spotify' ? <Music size={20} color="#1db954" /> :
                                                            <Radio size={20} color="#3b82f6" />}
                                                    <div style={{ flex: 1, overflow: 'hidden' }}>
                                                        <p style={{ fontWeight: 'bold', marginBottom: '2px' }}>{item.title}</p>
                                                        <p style={{ fontSize: '0.75rem', color: '#64748b', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{item.url}</p>
                                                    </div>
                                                    <span style={{ fontSize: '0.7rem', color: '#475569', textTransform: 'uppercase' }}>{item.type}</span>
                                                    <button onClick={() => startEdit(item)} style={{ background: '#3b82f6', border: 'none', color: 'white', padding: '0.5rem', borderRadius: '4px', cursor: 'pointer' }}><Edit2 size={16} /></button>
                                                    <button onClick={() => handleDelete(item.id)} style={{ background: '#ef4444', border: 'none', color: 'white', padding: '0.5rem', borderRadius: '4px', cursor: 'pointer' }}><Trash2 size={16} /></button>
                                                </div>
                                            )}
                                        </div>
                                    ))
                                )}
                            </div>
                        </div>
                    </>
                ) : activeView === 'users' ? (
                    renderUsersView()
                ) : activeView === 'ads' ? (
                    renderAdsView()
                ) : activeView === 'channels_news' ? (
                    renderChannelsNewsView()
                ) : (
                    <div>Configuración (Próximamente)</div>
                )}
            </main>
        </div>
    );
}
