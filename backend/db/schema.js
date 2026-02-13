const { pgTable, serial, text, boolean, timestamp, integer } = require('drizzle-orm/pg-core');

// ============================================================
//  CONTENT TABLE
// ============================================================
const content = pgTable('content', {
    id: serial('id').primaryKey(),
    title: text('title').notNull(),
    type: text('type').default('youtube'),
    url: text('url').notNull(),
    is_premiere: boolean('is_premiere').default(false),
    cover_image: text('cover_image'),
    tags: text('tags'),
    expires_at: timestamp('expires_at'),
    channel_name: text('channel_name'),
    manual_priority: boolean('manual_priority').default(false),
    created_at: timestamp('created_at').defaultNow(),
});

// ============================================================
//  USERS TABLE
// ============================================================
const users = pgTable('users', {
    id: serial('id').primaryKey(),
    name: text('name').notNull(),
    email: text('email').notNull().unique(),
    password: text('password').notNull(),
    role: text('role').default('user'),
    avatar: text('avatar'),
    created_at: timestamp('created_at').defaultNow(),
});

// ============================================================
//  USER ADS TABLE
// ============================================================
const userAds = pgTable('user_ads', {
    id: serial('id').primaryKey(),
    user_id: integer('user_id').references(() => users.id),
    flyer_url: text('flyer_url').notNull(),
    media_type: text('media_type'),   // 'url' | 'video'
    media_url: text('media_url'),
    status: text('status').default('pending'),
    payment_id: text('payment_id'),
    paid_at: timestamp('paid_at'),
    approved_at: timestamp('approved_at'),
    expires_at: timestamp('expires_at'),
    rejection_reason: text('rejection_reason'),
    created_at: timestamp('created_at').defaultNow(),
});

// ============================================================
//  CHANNELS TABLE
// ============================================================
const channels = pgTable('channels', {
    id: serial('id').primaryKey(),
    platform: text('platform').notNull().unique(),
    url: text('url'),
    is_active: boolean('is_active').default(true),
    label: text('label'),
});

// ============================================================
//  NEWS TABLE
// ============================================================
const news = pgTable('news', {
    id: serial('id').primaryKey(),
    title: text('title').notNull(),
    subtitle: text('subtitle'),
    description: text('description'),
    image_url: text('image_url'),
    video_url: text('video_url'),
    action_url: text('action_url'),
    created_at: timestamp('created_at').defaultNow(),
    is_active: boolean('is_active').default(true),
});

module.exports = { content, users, userAds, channels, news };
