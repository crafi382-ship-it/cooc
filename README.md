# LUNotebook — Flutter App

Offline-first notes app with Supabase cloud sync, AI writing tools, and note sharing.

---

## Quick Start

### 1. Add your Supabase credentials

Open `.env` and fill in your real values:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your_anon_key_here
```

### 2. Set up Supabase

Run `supabase_setup.sql` in the Supabase SQL Editor (Dashboard → SQL Editor).

Then create two storage buckets (Dashboard → Storage → New Bucket):
- `avatars` — Public
- `note-images` — Public

### 3. Make yourself admin

In the SQL Editor, run:
```sql
UPDATE user_profiles
SET is_admin = TRUE
WHERE user_id = (
    SELECT id FROM auth.users WHERE email = 'your-email@example.com'
);
```

### 4. Add your AI key

Sign in to the app → Settings → Admin Panel → Add your OpenRouter API key.

### 5. Build

```bash
flutter pub get
flutter run
# or for release APK:
flutter build apk --release
```

---

## Project Structure

```
lib/
├── main.dart                    App entry point
├── app_route.dart               Routing
├── app_theme.dart               Light/dark themes
├── utils/
│   └── app_error.dart           Central error sanitiser
├── models/
│   └── note_model.dart          Note data model
├── database/
│   └── local_db.dart            SQLite (offline storage)
├── providers/
│   ├── theme_provider.dart      Dark mode state
│   └── settings_provider.dart   Sync toggle state
├── services/
│   ├── auth_service.dart        Supabase auth
│   ├── profile_service.dart     User profiles
│   ├── note_service.dart        Note CRUD
│   ├── share_service.dart       Note sharing
│   ├── admin_service.dart       API key management
│   ├── ai_service.dart          AI writing tools
│   ├── sync_service.dart        Background sync
│   └── image_service.dart       Camera/gallery + upload
├── screens/
│   ├── splash_screen.dart
│   ├── login_page.dart
│   ├── register_page.dart
│   ├── forgot_password_page.dart
│   ├── notes_home_screen.dart
│   ├── notes_editor_screen.dart
│   ├── trash_screen.dart
│   ├── settings_screen.dart
│   ├── profile_screen.dart
│   ├── admin_screen.dart
│   ├── share_note_screen.dart
│   └── view_shared_note_screen.dart
└── widgets/
    ├── auth_widgets.dart
    ├── ai_toolbar.dart
    └── background_picker.dart
android/
├── app/src/main/
│   ├── AndroidManifest.xml      All permissions + FileProvider
│   └── res/xml/
│       └── file_paths.xml       FileProvider paths
supabase_setup.sql               DB schema + RLS policies
```

---

## Security Notes

- All Supabase/HTTP errors are filtered through `lib/utils/app_error.dart` — no internal details are ever shown to users.
- No API keys are hardcoded anywhere in the app. Add them via the Admin Panel.
- Row Level Security (RLS) is enabled on all tables.
