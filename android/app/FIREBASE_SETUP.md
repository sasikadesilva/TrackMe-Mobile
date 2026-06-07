# Firebase Setup

1. Go to https://console.firebase.google.com
2. Create a new project (or use existing)
3. Add Android app:
   - Package name: `com.trackme.app`
   - App nickname: TrackMe
4. Download `google-services.json`
5. Place it in this directory (`android/app/google-services.json`)

Without this file, push notifications won't work but all other app features will function normally.
