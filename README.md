# Buddy Bounce

A polished, zero-ad, 100% offline, kid-safe 2D physics ragdoll toy sandbox built with Godot 4 for Android phones and tablets.

## Highlights

- **100% Kid-Safe Slapstick:** Pure Pixar/Toy-Story meets Tom-and-Jerry cartoon comedy—dizzy stars, cream pies, paint splats, ice cubes, soap bubbles, rubber ducks, confetti, and giggles. Zero blood, gore, ads, IAPs, timers, or internet permissions.
- **10-Part Articulated 2D Ragdoll Physics:** Continuous collision detection (`CCD_MODE_CAST_SHAPE`), strict non-self-colliding layer masks, `PinJoint2D` anatomical limits, soft posture recovery, multi-touch velocity-smoothed grab & fling, and dynamic viewport wall bounds for phones (`20:9`) and tablets (`16:10` / `4:3`) in portrait or landscape.
- **Dynamic Expression & Juice Pipeline:** 7 live Buddy expressions (`IDLE` with blinking & eye tracking, `GRABBED`, `FLYING`, `DIZZY` with orbiting stars, `LAUGHING`, `FROZEN`, `SPLASHED`), custom Vulkan squash-and-stretch/frost/wet `.gdshader`, trauma camera shake, guarded micro-hitstop, persistent `SubViewport` splat decal wall, and a one-tap **Sparkle Shower** wash button.
- **16 Interactive Sandbox Toys (4 Icon Tabs):**
  - *Hands & Fun:* Grab & Fling Hand, Tickle Feather, Giant Spring Boxing Glove, Trampoline Pad (up to 3).
  - *Launchers & Splats:* Paintball Blaster, Cream Pie Cannon, Water Balloon Launcher (washes paint!), Confetti Party Cannon.
  - *Crazy Physics Toys:* Bouncy Beach Balls & Squeaky Rubber Ducks, Placeable Turbo Fan Blower, Gravity Magnet Vortex, Zero-Gravity Switch.
  - *Elemental Magic:* Freeze Ray (shatterable sliding ice cube), Giant Soap Bubble Gun, Popcorn Bouncy Bomb, Plush Squeaky Anvil Drop.
- **4 Swappable Room Themes & 8 Buddy Outfits:** Sunny Playroom, Space Station Lab, Backyard Park, and Candy Ice Castle (slippery ice floor!), plus 8 unlockable outfits and a discreet 2-second press-and-hold **Parents: Unlock All Toys** toggle in Settings.
- **Zero-Latency Audio:** 27 procedural 48 kHz cartoon SFX routed through `AudioStreamRandomizer` + Master bus limiter, plus a toggleable loopable marimba/ukulele soundtrack.

---

## Install & Auto-Update with Obtainium

1. Install [Obtainium](https://github.com/ImranR98/Obtainium) on your Android phone or tablet.
2. Tap **Add App** and paste this repository URL:
   ```
   https://github.com/haseebicious-apps/buddy-bounce
   ```
3. Obtainium automatically detects the signed `BuddyBounce-*-arm64.apk` release asset from **GitHub Releases** and notifies you whenever a new version tag is published.

---

## CI/CD Release Setup (GitHub Actions)

The release workflow [`.github/workflows/release-apk.yml`](.github/workflows/release-apk.yml) pins Godot **`4.7.2-stable`** with cached Android export templates and publishes signed `arm64-v8a` APKs directly to GitHub Releases (never consuming Actions artifact storage).

### Required Repository / Organization Secrets

Configure these 4 secrets in **Settings → Secrets and variables → Actions**:

| Secret | Description |
| :--- | :--- |
| `KEYSTORE_BASE64` | Base64-encoded PKCS12 (`.p12`) release signing keystore (`base64 -w 0 release.p12`) |
| `KEYSTORE_PASSWORD` | Password for the PKCS12 keystore |
| `KEY_ALIAS` | Alias of the signing key inside the keystore |
| `KEY_PASSWORD` | Password for the signing key |

### Triggering a New Release

Push a semantic version tag:

```bash
git tag v1.0.0
git push origin v1.0.0
```

Or run **Actions → Release Android ARM64 APK → Run workflow** manually with a target version tag.
