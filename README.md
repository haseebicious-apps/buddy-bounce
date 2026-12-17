# Buddy Bounce

A hilarious, zero-ad, 100% offline, kid-safe 2D physics ragdoll slapstick sandbox built with Godot 4 for Android phones and tablets.

## Highlights

- **Laugh-Out-Loud Spoken Cartoon Reactions:** 25 pre-baked offline spoken cartoon voice lines—Buddy reacts dynamically whenever you punch, fling, blast, zap, pie, freeze, tickle, or toss him into machines (*"Ouch! Hey, that hurt!"*, *"Ow! My butt!"*, *"Oh my gosh! Why?!"*, *"WHOA! Mommy!"*, *"Hehehe! Stop, that tickles!"*, *"Wait! Not the wood chipper! Ouch!"*).
- **Kick-the-Buddy KO Progress Bar & Unlocks:** Every hit, shot, zap, pie, rocket, and contraption launch fills the **KO Level Meter** at the top of the screen. Reaching 100% triggers a celebratory **K.O. Level-Up** fanfare, awards bonus coins, and automatically unlocks the next crazy gun or cartoon machine!
- **Dedicated Bottom-Right Grab Hand + Landscape-Ready Toy Dock:**
  - Large floating circular **Grab & Fling Hand** button on the bottom-right so kids can grab, dangle, slam, or drop Buddy into machines at any time.
  - Generous 4-tab dock sized cleanly for both portrait/landscape phones and tablets, with bold 1-word labels and helpful hint toasts.
- **16 Interactive Weapons, Splats, & Cartoon Contraptions (4 Tabs):**
  - *Slapstick & Fun:* Spring Boxing Glove (**Punch**), **Pop Gun** (rapid-fire cork blaster), **Tickle** Feather, **Bounce** Trampoline.
  - *Splats & Zappers:* Tap-targeted **Paint** Blaster, Cream **Pie** Cannon, **Water** Balloon (washes paint!), and Cartoon Plasma **Zapper**.
  - *Big Guns & Boom:* Suction-Cup **Plunger** Bow, Toy Bazooka **Rocket**, Ticking Popcorn **Bomb**, and Heavy Plush **Anvil**.
  - *Funny Machines & Magic:* Cartoon **Wood Chipper** (toss Buddy in for wild shaking, confetti spray, and rocket ejection!), **Spinner** Wash-Cycle Contraption, **Freeze** Ray, and Auto-Despawning Squeaky **Ducks** & Beach Balls (9s lifetime, max 8 — zero clutter!).
- **4 Swappable Room Themes & 8 Buddy Outfits:** Sunny Playroom, Space Station Lab, Backyard Park, and Candy Ice Castle (slippery ice floor!), plus 8 outfits and a discreet 2-second press-and-hold **Parents: Unlock All Toys** toggle in Settings.
- **100% Private & Offline:** Zero internet permissions, zero ads, zero IAPs, zero analytics.

---

## Install & Auto-Update with Obtainium

1. Install [Obtainium](https://github.com/ImranR98/Obtainium) on your Android phone or tablet.
2. Tap **Add App** and paste this repository URL:
   ```
   https://github.com/haseebicious-apps/buddy-bounce
   ```
3. Obtainium automatically detects the signed `BuddyBounce-*-arm64.apk` release asset from **GitHub Releases**.

---

## CI/CD Release Setup (GitHub Actions)

The release workflow [`.github/workflows/release-apk.yml`](.github/workflows/release-apk.yml) pins Godot **`4.7.2-stable`** with cached Android export templates and publishes signed `arm64-v8a` APKs directly to GitHub Releases.

### Required Repository / Organization Secrets

| Secret | Description |
| :--- | :--- |
| `KEYSTORE_BASE64` | Base64-encoded PKCS12 (`.p12`) release signing keystore |
| `KEYSTORE_PASSWORD` | Password for the PKCS12 keystore |
| `KEY_ALIAS` | Alias of the signing key inside the keystore |
| `KEY_PASSWORD` | Password for the signing key |

### Triggering a New Release

```bash
git tag v1.0.0
git push origin v1.0.0
```
