# SlapPhone 👋📱

Slap your iPhone. It complains.

SlapPhone listens to the iPhone's motion sensor. When it feels a sharp smack it
fires back with a *thwack*, a spoken protest (or one of your own sounds), a
haptic jolt, a screen shake and a red flash. Slap it again quickly and the combo
meter climbs, along with its outrage.

There are two versions with the same features:

| | **Web version** (`docs/`) | **Native app** (`SlapPhone/`) |
|---|---|---|
| Install | Open a link in Safari | Xcode on a Mac, or sideload the cloud-built `.ipa` |
| Needs | Nothing | An Apple ID |
| Custom sounds stored | In Safari's storage on the phone | In the app's Documents folder |

---

## How to use it

### 1. Get it on your phone

**Web version (easiest).** On your iPhone, open
**https://officialrrated1231-code.github.io/slap-iphone/** in **Safari**.
That link goes live once GitHub Pages is switched on (see [Publishing](#publishing)).

- **Install it like an app:** tap **Share → Add to Home Screen**, the same
  way as the Budget app. The start screen reminds you until you do. Once
  installed, SlapPhone opens full screen from its own icon, works offline
  (a service worker keeps a copy on the phone), and Safari keeps your custom
  sounds safe. *Settings → Install on iPhone* shows whether it's installed.
- Tap **Start**, then **Allow** when it asks for motion access.

**Native app.** See [Building the native app](#building-the-native-app).

### 2. Before you slap

- **Turn off silent mode** (the switch or Action button on the side) and turn
  the volume up. The native app plays even in silent mode; Safari may not.
- The screen stays awake while SlapPhone is open. It only listens while it is
  open on screen: iOS pauses it in the background.

### 3. Slap it

Give the phone a firm smack: on its back, its side, or on the table next to it.
Then watch the screen:

- **The face** changes with how hard you hit: 😣 → 😖 → 😫 → 😵. It goes 😡 at
  a 5× combo and 🤬 at 8×.
- **The line under the face** is what it said, or which of your sounds played.
- **COMBO** counts slaps that land within 1.5 seconds of each other. Long
  combos unlock the angriest lines.
- **The bar** is the live impact meter. The white mark is the trigger point:
  anything that pushes the bar past it into red counts as a slap.
- **Bottom row:** total slaps, your best combo, and the current voice.

Tap the face to fire a test slap without hitting anything.

### 4. Settings (⚙︎ button, top right)

- **Sensitivity.** Drag toward ✋ if it reacts to walking or putting the phone
  down. Drag toward 👆 if it misses real slaps. The caption shows the trigger
  force in g.
- **Voice:**
  - 🤕 Ouch: classic pain
  - 💅 Sassy: "I'm calling my lawyer."
  - 🎭 Shakespeare: "Et tu, Brute?"
  - 🤖 Robot: "Structural integrity compromised."
  - 🐿️ Squeaky: high-pitched
  - 🎙️ My sounds: your own recordings and files
  - 👋 SFX only: just the smack
- **Slap sound / Haptics.** Turn the *thwack* and the vibration on or off.
  Haptics need iOS 18 or later in Safari.
- **Test slap / Reset stats.**

### 5. Custom sounds 🎙️

Make SlapPhone yell in your own voice, your friend's, or with any clip you like.

**Add sounds.** In the web version, scroll Settings down to **My sounds**. In
the native app, tap **Settings → My sounds**. Then:

- **🎙️ Record a sound.** Tap it, allow the microphone, and yell. It stops on
  its own after 5 seconds, or tap **Stop recording** sooner. Slap detection
  pauses while you record, so handling the phone won't set it off.
  Recordings are named *Recording 1*, *Recording 2*, and so on.
- **📂 Import MP3 or audio file.** Pick **MP3**, M4A, WAV, AIFF or CAF files from
  the Files app, iCloud Drive or your downloads. You can pick several at once.
  Anything that isn't playable audio is rejected with a message.
  - **Long tracks are fine.** A whole MP3 song keeps only its first 8 seconds,
    with a short fade at the end. The web version stores just that clip, so a
    song doesn't fill your phone's storage; the app stops it after 8 seconds.
  - **Getting an MP3 onto your iPhone:** save it to the Files app first, for
    example from an email or message attachment (*Save to Files*), AirDrop, or
    iCloud Drive. Songs bought or streamed in Apple Music or Spotify are
    copy-protected and can't be imported.

**Use them.** Select **🎙️ My sounds** as the voice. In the native app you can
also tap **Use my sounds for slaps**. Each slap then plays one of your sounds
at random, never the same one twice in a row. Harder slaps play louder, and a
new slap cuts off the previous sound mid-yell.

**Manage them:**

- *Web:* ▶ plays, ✎ renames, ✕ deletes.
- *App:* tap ▶ to play, and swipe left on a sound to **Rename** or **Delete** it.

The name you give a sound is what appears under the face when it plays.

**Where they're kept.** Sounds stay on your phone and are never uploaded. In
the web version they live in Safari's storage for that site. Safari can clear
that storage for sites you haven't used in a while, unless you've added
SlapPhone to your Home Screen. Clearing Safari's website data also deletes
them. Keep the original files if they matter to you.

**Tips:**

- Short, punchy clips work best: under 2 seconds.
- Hold the phone 20–30 cm from your mouth when recording, so it doesn't clip.

---

## Building the native app

Requires an **iPhone on iOS 16 or later**.

**With a Mac (Xcode 15 or later):**

1. Open `SlapPhone.xcodeproj`.
2. Select the **SlapPhone** target → *Signing & Capabilities*. Pick your Team
   and change the bundle identifier, for example to `com.yourname.SlapPhone`.
3. Plug in your iPhone, choose it as the run destination, and press ⌘R.
4. On first run, go to *Settings → General → VPN & Device Management* on the
   phone and trust your developer certificate.

The simulator has no motion sensor; tapping the face still works there.

**Without a Mac:** `.github/workflows/ios-build.yml` compiles the app on a
GitHub macOS runner whenever app code changes, and uploads an **unsigned**
`SlapPhone-unsigned.ipa` (Actions tab → latest run → Artifacts). Install it
from a Windows PC or Mac with a sideloading tool such as Sideloadly or AltStore,
using your Apple ID. With a free Apple ID the install expires after 7 days;
reinstalling resets it.

## Publishing

The web version is served by GitHub Pages: **Settings → Pages → Deploy from a
branch**, then choose the branch and the `/docs` folder. Safari only allows
motion and microphone access over HTTPS, which Pages provides.

## How detection works

Both versions sample acceleration with gravity removed (100 Hz natively, about
60 Hz in Safari). Each sample is compared with the previous one. A slap
produces a near-instant spike in that change (the *jerk*), while walking,
waving or tilting the phone changes smoothly. A slap is any jerk above the
threshold, which runs from 3.2 g down to 0.5 g depending on sensitivity. Hits
less than 350 ms apart count once. Intensity, from 0 to 1, is how far past the
threshold the jerk went.

At maximum sensitivity, putting the phone down hard counts as a slap. That's
arguably correct.

Please slap responsibly. Your screen is not covered.
