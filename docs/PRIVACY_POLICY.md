# Privacy Policy — PlayAll (All in One Video Player)

**Effective Date:** January 1, 2027  
**App Name:** PlayAll — All in One Video Player (`com.playall.videoplayer`)

PlayAll ("we", "our", or "the App") respects your privacy. This Privacy Policy explains how information is handled when you use our iOS application.

## 1. Media Files, Photos & Local Storage
- **Photos Library Access (`NSPhotoLibraryUsageDescription`)**: Used solely to display your device's videos inside your local library and allow you to import selected videos or extract audio on-device.
- **Device Files & Cable Sharing**: Files imported from iOS Files, Wi-Fi File Transfer, or Finder/iTunes File Sharing remain stored locally on your device inside the App sandbox.
- **Zero Media Uploads**: We do **not** upload, collect, inspect, or store your personal videos, photos, audio files, playlists, or Private Vault items on external servers.

## 2. Private Vault & Biometrics (Face ID / Touch ID)
- Your Private Vault passcode and recovery answer are hashed locally using SHA-256 on your device.
- Face ID / Touch ID authentication (`NSFaceIDUsageDescription`) is processed strictly by Apple's iOS `LocalAuthentication` / Secure Enclave framework. We never receive or store biometric data.

## 3. Local Network, Wi-Fi Transfer & Media Servers
- **Local Network Access (`NSLocalNetworkUsageDescription`)**: Used exclusively when you start the local Wi-Fi File Transfer HTTP server on your LAN, discover AirPlay/Cast receivers, or connect to your own local NAS/SMB/FTP/WebDAV/Plex/Emby/Jellyfin servers.
- Server addresses, tokens, or cloud access credentials you enter are stored locally on your device (`SharedPreferences`) and sent directly to the servers you choose to connect to.

## 4. Built-In Web Browser, URL Streams & IPTV
- PlayAll does not provide, host, or monitor external websites, stream URLs, or IPTV playlists.
- When you open websites in the built-in browser or stream remote links, your device communicates directly with those third-party URLs under their respective privacy policies.
- You can clear watch history or enable **Incognito Playback** anytime under **Settings → Privacy**.

## 5. Subtitles Search
- When you explicitly tap **Search** in the Subtitles panel, your search query and subtitle language are sent to the **OpenSubtitles REST API** (`api.opensubtitles.com`) solely to fetch matching subtitle files.

## 6. In-App Purchases & App Diagnostics
- Subscriptions and Lifetime unlocks are processed securely by **Apple App Store (StoreKit)**. We do not collect or have access to your credit card or Apple billing details.
- Basic app configuration and stability initialization uses Google **Firebase Core** (`GoogleService-Info.plist`).

## 7. Notifications
- With your permission, PlayAll schedules local on-device playback reminders via iOS `UNUserNotificationCenter`. You can disable reminders anytime under **Settings → Notifications** or iOS Settings.

## 8. Children's Privacy
- PlayAll is not directed to children under 13 and does not knowingly collect personal information from children.

## 9. Changes & Contact
We may update this Privacy Policy from time to time. Updates will be posted on this page with an updated effective date.

For privacy or support inquiries, contact: **support@playallplayer.com** *(replace with your real support email before publishing)*.
