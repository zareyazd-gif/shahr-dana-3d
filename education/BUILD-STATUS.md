# Build status — 2026-11-28

- Dedicated launcher build 46116073596 and education checks 46116070375 passed. These are CI results, not physical-device acceptance.
- Release candidate workflow added at af8173ef263d9a7ebbbf5d28296bce496bf0c5b6. It builds optimized non-debug binaries, checks embedded launcher and game files, and signs a test APK with a temporary CI key. This key is not suitable for updates or production distribution. A stable authorized signing key is still needed before final delivery.
- Next: inspect release build logs and artifacts; verify launcher, Persian glyph shaping, world creation/resume and gameplay on Android. Do not mark runtime acceptance based solely on CI.
- Education: 50 pilot questions, not yet textbook-validated. Remaining: 1550 questions, textbook references, integration with game events, profiles, robot/audio, prayer/time controls, lands/stages, rewards and safe competitions.
- Preserve original Glitch mechanics and licensing. No duplicate builds while active.

## Batch development
- Release candidate build 46130625244 and education checks 46130632300 completed successfully. Physical-device acceptance and production signing are still pending.
- Added three independent local player slots to the launcher, optional local display names, separate Glitch worlds, persisted selected slot, and migration of a single existing Glitch world for slot one. Names are not used in world paths or sent to a server. No photos or parental controls yet.
- Expanded launcher unit tests and added them to the lightweight CI checks. The new tests and actual Android behavior still need verification.
- Batch policy: continue developing independent modules and run lightweight checks; build an APK only at an integration milestone or when an Android/runtime blocker requires it. Do not rebuild after every data or Lua edit.

- Profile CI 46177903665 passed. Added standalone daily 40-minute budget arithmetic and boundary/reset tests to lightweight CI. Not yet wired to engine, persistent shared-device budget or prayer schedule; no runtime enforcement claimed.

- Budget arithmetic CI 46256146528 passed. Added singleplayer per-world persistent 40-minute enforcement and mocked restart/shutdown test; device-wide cross-profile limit and prayer scheduling remain pending. New CI not yet verified. Removed fixed 50-question runtime assertion to permit future validated bank expansion. No APK rebuild requested.

- CI 46269552780 passed persistent per-world budget checks. Added unique form-session tokens to reject stale answer submissions even when reopening the same question or retrying a wrong answer; expanded regression checks and removed fixed question-count loop in CI. New CI pending. No APK rebuild. Textbook bank, shared-device budget and game-event integration remain pending.

- CI 46275149455 passed stale-form regression checks. Generalized the bank validator for text and numeric options and all six subjects, with a separate final-bank structural gate for exact quotas and official source metadata. Existing pilot and runtime JSON remain unchanged. Added tests for pilot compatibility and rejection of unreviewed/incomplete final banks. New CI pending; no textbook verification or new questions claimed. Excel workbook and source review remain pending. No APK rebuild.

- CI 46323749330 failed in test_bank.py: the raw URL regex contained doubled backslashes, rejecting a valid official-domain test URL. Corrected escaping and added rejection tests for lookalike domains, HTTP and whitespace. New CI pending; no source verification or APK rebuild claimed.

- CI 46325491953 passed corrected URL validation. Added XLSX export/import tooling, editable source metadata, subject and answer dropdowns, draft defaults, and round-trip/formula rejection tests. New CI pending. Workbook tooling does not validate textbook content or expand the 50-question pilot. No APK rebuild.

- CI 46333871488 passed Excel round-trip and validation checks. Added CI export and downloadable artifact for the existing 50-question draft workbook; artifact generation awaits CI. No claim of textbook verification or final bank completion. No APK rebuild.

- CI 46341601510 passed workbook export and existing regression checks. Added local practice-opening and read-only progress API for future Glitch event adapters, Persian command description and regression assertions. No upstream event integration claimed; new CI pending. No APK rebuild.

- CI 46343383269 passed local practice/progress API checks. Added Persian educational progress menu and start/back controls with a local API and regression test invalidating previous practice forms. Actual Glitch menu entry and Android rendering remain pending; new CI not yet verified. No APK rebuild.

- CI 46353505510 passed educational menu regression checks. Connected the existing Glitch inventory practice button handler to the Persian progress menu instead of opening a question directly; added a regression check for the empty-form inventory event and start action. The existing release packaging already inserts this button. Android interaction remains unverified. New CI pending; no APK rebuild.

- CI 46355422929 passed inventory-menu adapter checks. Added optional educational menu on standard Luanti respawn callback, returning false to preserve normal respawn; mocked regression verifies menu and return value. Glitch custom loss mechanics and actual Android display still need integration verification. New CI pending; no APK rebuild.

- CI 46360690560 passed respawn adapter regression. Changed incorrect-answer feedback to avoid revealing the solution before a successful retry; corrected completion wording for future bank expansion. Added feedback regression assertions. New CI pending; no APK rebuild. Textbook bank and actual Glitch event integration remain pending.

- CI 46373342182 passed retry feedback checks. Added unique menu session tokens, invalidation on practice entry/close/leave, and stale menu regression checks. New CI pending; no APK rebuild. Textbook bank and Glitch treasure/gate adapters remain pending.

- CI 46391752585 passed stale menu checks. Fixed completion screen dropping the final correct-answer explanation; added regression assertion and generalized test output. New CI pending. No APK rebuild; device acceptance and textbook bank remain pending.

- CI 46489610673 passed the final-question feedback regression. Added 48 original draft mathematics questions in bank/grade2-math-draft-02.csv (commit 9240f643b867fec839f2c1bef282d99ec8e7c3b3); 48 unique prompts and four distinct options per question checked during generation, and all rows deliberately marked draft. Topic selection used the secondary 1405–1406 chapter listing https://www.daneshchi.ir/riazi-2/; official textbook pages have not been independently verified. Do not copy textbook content, invent page references, or mark these drafts verified. Existing 50-question runtime bank unchanged. Next: verify questions against official textbook pages and expand the draft bank; no APK rebuild requested.

- CI 46582149155 passed. Added 24 original science practice drafts and an aggregate CSV/XLSX review exporter with duplicate ID/prompt, options, grade, quota and review-metadata checks plus round-trip tests and CI artifact. Official textbook edition/page not retrieved; all new rows remain draft and are NOT counted as verified. Total intended inventory 122 (98 math, 24 science); runtime pilot unchanged. New CI pending. No APK rebuild or schedule change.

- CI 46587883643 failed: the draft aggregator treated legitimate comparison drills (M2-031 and M2-033) sharing a stem but containing different choices as duplicates. Corrected identity to subject + normalized stem + unordered options, consistent with the pilot validator. Added regression covering different choices and shuffled duplicate choices; original bank and runtime unchanged. CI verification pending; no APK rebuild or schedule changes.

- CI 46588268655 passed duplicate detection and workbook checks. Added 28 original science and 32 original math drafts; total intended inventory 182 (130 math, 52 science). Checked new IDs, stems and distinct answer options before committing. Science topic selection referenced secondary chapter listing https://www.daneshchi.ir/oloom-2/; official portals https://chap.sch.ir and https://chap.oerp.ir timed out and secondary PDF exceeded retrieval limit. No official page or edition verification claimed; draft fields remain blank and runtime bank unchanged. CI pending. No APK rebuild or schedule change.

- CI 46588580085 passed. Added 30 original Persian reading/language exercises and 30 spelling recognition exercises (not audio dictation); aggregate inventory now intended 242 rows: 130 math, 52 science, 30 Persian, 30 spelling. Checked distinct stems and four distinct options; added inventory assertions. No verified textbook references: edition, page and URL deliberately blank and review status draft. Runtime bank unchanged; new CI pending. No APK rebuild or schedule change.

- CI 46592218554 passed. Added 30 original Quran and 30 Islamic education draft exercises. Topic orientation based on secondary contents listings https://www.daneshchi.ir/quran-2/ and https://www.daneshchi.ir/hediyeh-aseman-2/; official textbook pages not verified. All rows remain draft with blank edition/page/source URL. Visual identification of Quran marks is not equivalent to audio reading; real glyph rendering and licensed audio remain pending. Checked unique stems, four distinct options and IDs; aggregate inventory intended 302 (130 math, 52 science, 30 Persian, 30 spelling, 30 Quran, 30 gifts). Added inventory regression assertions. Runtime pilot unchanged; no APK build or schedule change. New CI pending.

- CI 46593245498 passed six-subject draft and workbook checks. Added explicit final-bank candidate preparation, only after the existing exact quota/verified-source structural gate. Preserves installed question ID order to protect existing index-based profile progress; refuses missing IDs, duplicate IDs and overwriting files. Added tests for reorder, append, missing IDs and no-overwrite. This does not certify source accuracy or activate unverified questions. Current runtime bank remains 50; draft inventory remains 302. New CI pending, no APK rebuild or schedule change.

- CI 46595316050 passed final-bank candidate checks. Added local treasure/gate challenge API and one-time per-player/world educational badge flags, with retry, stale submission, cancellation, profile isolation, and exhausted-bank regression checks. API is not yet attached to real Glitch treasure or gate nodes; no map or progression changes. Existing practice remains available; no APK rebuild or schedule change. CI pending.

- CI 46595490332 passed event challenge checks. Added an independent 8-group/32-stage educational overlay, accessible from the education menu. Sequential badges persist locally; stages can be completed even after ordinary practice is exhausted, without duplicating ordinary practice points. Existing Glitch maps remain untouched. Group names are provisional, and current stage questions reuse the 50-question math pilot regardless of group; do not claim subject-specific or physical level integration. Upstream pinned Codeberg source directory could not be retrieved via web, so actual sector/collectible hook work remains pending. Added mocked tests for stage completion, isolation, retries and ordinary score preservation. New CI pending; no APK rebuild or schedule change.

- CI 46598983332 passed the independent 32-stage overlay checks. Added deterministic, offline Persian robot-guide text screen and menu navigation with guidance based on local stage/practice progress. No external AI, voice recording, or audio asset. New regression covers contextual guidance, returning to the menu, stale forms and forged actions. Physical robot avatar, licensed Persian speech/recitation, actual Glitch map integration and Android rendering remain pending. Runtime question bank unchanged; no APK rebuild or schedule change. New CI pending.
