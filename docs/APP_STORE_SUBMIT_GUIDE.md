# PlayAll — Full App Store Connect Submission Guide

Follow these exact steps to build via Codemagic and submit **All in one - Video Player (`com.playall.videoplayer`)** for Apple App Review.

---

## Step 1: Codemagic Build (Upload `.ipa` to TestFlight / App Store Connect)
1. In Codemagic → **`VideoPlayerMJ` → Settings → Environment variables**:
   - Ensure group **`ios_credentials`** has **`CERTIFICATE_PRIVATE_KEY`** (matching your Apple Distribution Certificate, or revoke unused old certs on `developer.apple.com` if using a freshly generated RSA key).
2. Under **Settings → Integrations**, ensure **App Store Connect** is set to **`Codemagic`**.
3. Run workflow **`ios-release`** (`codemagic.yaml`) on branch **`main`**.
4. Wait ~10–15 minutes for the build to succeed and upload to **App Store Connect → TestFlight**.

---

## Step 2: Finish In-App Purchases & Subscriptions
1. Go to **App Store Connect → Business** and verify the **Paid Apps** agreement is **Active**.
2. In **Monetization → In-App Purchases**:
   - Open `PlayAll Lifetime Pro` (`com.playall.videoplayer.lifetime`, Non-Consumable).
   - Set Price to **₹1,999.00** (matching `LifeTime` in the app), add English (U.S.) Display Name & Description, upload [iap_review_screenshot_1242x2208.png](screenshots/iap_review_screenshot_1242x2208.png) under **Review Information**, and click **Save**.
3. In **Monetization → Subscriptions → `PlayAll Premium`**:
   - Open `PlayAll Monthly` (`com.playall.videoplayer.monthly`, 1 Month): set **₹299.00**, add **3-Day Free** Introductory Offer, localization, upload [iap_review_screenshot_1242x2208.png](screenshots/iap_review_screenshot_1242x2208.png), click **Save** → **Add for Review**.
   - Open `PlayAll Yearly` (`com.playall.videoplayer.yearly`, 1 Year): set **₹1,299.00**, add **7-Day Free (1 Week)** Introductory Offer, localization, upload [iap_review_screenshot_1242x2208.png](screenshots/iap_review_screenshot_1242x2208.png), click **Save** → **Add for Review**.

---

## Step 3: App Privacy & General Info
1. **General → App Information**:
   - Name: `All in one - Video Player`
   - Subtitle: `HD Video, Music & IPTV Player`
   - Primary Category: `Entertainment` | Secondary Category: `Photo & Video`
   - **Content Rights**: Select *"This app does not contain, show, or access third-party content"* (or confirm user-supplied media/playlists — Apple treats media players that only play user-loaded files/URLs cleanly when you include the IPTV disclaimer).
   - **Age Rating**: Answer the questionnaire honestly. Because PlayAll includes an **Unrestricted Web Access** built-in browser (`Browse` tab), select **Yes** to *Unrestricted Web Access* (this sets Age Rating to **17+** automatically, preventing an Apple rejection for under-rating a browser!).
2. **Trust & Safety → App Privacy**:
   - Set **Privacy Policy URL** to `https://sites.google.com/view/allinone-videoplayer/home` (matching [PRIVACY_POLICY.md](PRIVACY_POLICY.md) / [privacy_policy.html](privacy_policy.html)).
   - Under **Data Types**: if using only local storage + StoreKit + `firebase_core` (no Firebase Analytics/AdMob tracking enabled; note `IS_ANALYTICS_ENABLED` and `IS_ADS_ENABLED` are `false` in `GoogleService-Info.plist`), select **Data Not Collected** (or declare Crash/Diagnostics if you add Crashlytics later).

---

## Step 4: Version `1.0 Prepare for Submission`
1. Go to **Distribution → iOS App → 1.0 Prepare for Submission**.
2. **Screenshots**:
   - **iPhone 6.1" / 6.3" Display**: Drag & drop all 5 files from [docs/screenshots/iphone_1179x2556/](screenshots/iphone_1179x2556/).
   - **iPad 12.9" / 13" Display**: Drag & drop all 5 files from [docs/screenshots/ipad_2048x2732/](screenshots/ipad_2048x2732/).
3. **Promotional Text, Description & Keywords**: Copy-paste from [APP_STORE_LISTING.md](APP_STORE_LISTING.md).
4. **Build**: Click **+ (Select a build)** and choose your uploaded Codemagic build.
   - *(Note: `ITSAppUsesNonExemptEncryption` is already `false` in `Info.plist`, so no manual export compliance step is needed!)*
5. **In-App Purchases and Subscriptions**: Click **+** and attach all 3 items (`com.playall.videoplayer.lifetime`, `com.playall.videoplayer.monthly`, `com.playall.videoplayer.yearly`).
6. **App Review Information**:
   - Provide your contact phone/email.
   - **Sign-in required**: Uncheck (no login is required to test core video/music playback).
   - **Review Notes** (paste this):
     ```text
     Thank you for reviewing PlayAll!
     - Local Media: Tap "Allow" for Photos access on the home screen to load device videos, or tap "+" -> "Import from Photos" / "Add From iOS Files".
     - In-App Purchases: Tap "PRO" (top right on Videos) or Settings -> "Upgrade" to test Monthly (3-day free trial), Yearly (7-day free trial), and Lifetime StoreKit purchases as well as "Restore".
     - IPTV & Network/Cloud: All playlists and server connections are strictly user-provided; PlayAll does not host or supply any streams or content.
     - Private Vault: Tap "Hide Videos" to set up a 4-digit passcode and Face ID lock.
     ```
7. **Version Release**: Choose *Automatically release this version* or *Manually release this version*.
8. Click **Save** → **Add for Review** → **Submit to App Review**!
