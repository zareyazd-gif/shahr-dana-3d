# Build status — 2026-11-28

- Dedicated launcher build 46116073596 and education checks 46116070375 passed. These are CI results, not physical-device acceptance.
- Release candidate workflow added at af8173ef263d9a7ebbbf5d28296bce496bf0c5b6. It builds optimized non-debug binaries, checks embedded launcher and game files, and signs a test APK with a temporary CI key. This key is not suitable for updates or production distribution. A stable authorized signing key is still needed before final delivery.
- Next: inspect release build logs and artifacts; verify launcher, Persian glyph shaping, world creation/resume and gameplay on Android. Do not mark runtime acceptance based solely on CI.
- Education: 50 pilot questions, not yet textbook-validated. Remaining: 1550 questions, textbook references, integration with game events, profiles, robot/audio, prayer/time controls, lands/stages, rewards and safe competitions.
- Preserve original Glitch mechanics and licensing. No duplicate builds while active.
