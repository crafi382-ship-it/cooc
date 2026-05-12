-- LUNotebook Supabase Setup
-- Run this entire file in the Supabase SQL Editor

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── NOTES TABLE ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS notes (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    title       TEXT NOT NULL DEFAULT '',
    content     TEXT NOT NULL DEFAULT '',
    color       TEXT NOT NULL DEFAULT '#FFFFFF',
    is_deleted  BOOLEAN NOT NULL DEFAULT FALSE,
    deleted_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE notes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "notes_select" ON notes FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "notes_insert" ON notes FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "notes_update" ON notes FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "notes_delete" ON notes FOR DELETE USING (auth.uid() = user_id);

-- ─── USER PROFILES TABLE ─────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_profiles (
    user_id      UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name TEXT,
    avatar_url   TEXT,
    bio          TEXT,
    is_admin     BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles_select" ON user_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "profiles_insert" ON user_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "profiles_update" ON user_profiles FOR UPDATE USING (auth.uid() = user_id);

-- ─── SHARED NOTES TABLE ──────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS shared_notes (
    id                UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    note_id           UUID NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
    shared_by         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    share_token       TEXT NOT NULL UNIQUE,
    shared_with_email TEXT,
    can_edit          BOOLEAN NOT NULL DEFAULT FALSE,
    title             TEXT,
    content           TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE shared_notes ENABLE ROW LEVEL SECURITY;

-- Anyone can read a shared note by token (for sharing to work without auth)
CREATE POLICY "shared_notes_select_by_token" ON shared_notes
    FOR SELECT USING (TRUE);

CREATE POLICY "shared_notes_insert" ON shared_notes
    FOR INSERT WITH CHECK (auth.uid() = shared_by);

CREATE POLICY "shared_notes_delete" ON shared_notes
    FOR DELETE USING (auth.uid() = shared_by);

CREATE POLICY "shared_notes_update" ON shared_notes
    FOR UPDATE USING (auth.uid() = shared_by);

-- ─── GEMINI / API KEYS TABLE ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS gemini_keys (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name       TEXT NOT NULL DEFAULT 'Key',
    key_value  TEXT NOT NULL,
    is_active  BOOLEAN NOT NULL DEFAULT TRUE,
    priority   INT NOT NULL DEFAULT 0,
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE gemini_keys ENABLE ROW LEVEL SECURITY;

-- Only admins can read keys
CREATE POLICY "keys_admin_select" ON gemini_keys
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM user_profiles
            WHERE user_id = auth.uid() AND is_admin = TRUE
        )
    );

CREATE POLICY "keys_admin_insert" ON gemini_keys
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM user_profiles
            WHERE user_id = auth.uid() AND is_admin = TRUE
        )
    );

CREATE POLICY "keys_admin_update" ON gemini_keys
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM user_profiles
            WHERE user_id = auth.uid() AND is_admin = TRUE
        )
    );

CREATE POLICY "keys_admin_delete" ON gemini_keys
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM user_profiles
            WHERE user_id = auth.uid() AND is_admin = TRUE
        )
    );

-- ─── STORAGE BUCKETS ─────────────────────────────────────────────────────────
-- Run these in the Supabase Dashboard → Storage → New Bucket:
-- 1. Bucket name: avatars       (Public: YES)
-- 2. Bucket name: note-images   (Public: YES)

-- ─── MAKE YOURSELF ADMIN ─────────────────────────────────────────────────────
-- After you sign up, run this to give yourself admin access.
-- Replace the email below with your own admin email address.
UPDATE user_profiles
SET is_admin = TRUE
WHERE user_id = (
    SELECT id FROM auth.users WHERE email = 'your-admin-email@example.com'
);

-- ─── INDEXES ─────────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_notes_user ON notes(user_id, is_deleted, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_shared_token ON shared_notes(share_token);
CREATE INDEX IF NOT EXISTS idx_shared_by ON shared_notes(shared_by);
CREATE INDEX IF NOT EXISTS idx_keys_priority ON gemini_keys(is_active, priority);
