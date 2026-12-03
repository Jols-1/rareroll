# RareRoll development roadmap

Phase 8 free weighted pack spawning and Phase 8.25 cleanup are implemented. The approved Phase 8 migration is applied live as `20261203152629`.

## Phase 8.5 ? deployed and verified

- Supplied public landing at `/` and protected CMS at `/admin/` deployed to InfinityFree.
- Grouped/mobile navigation, cards/rarities/weighted spawning, artwork, configuration/import/export, economy insights, publication/history, status and future module readiness verified live.
- Private immutable APK metadata registry implemented. Public downloads stay disabled pending separate owner approval and temporary administrator removal.
- Authenticated and anonymous checks, current API/client contract, all authored artwork and rolled-back publish/rollback verification pass. Release 12/draft 30 and 10 immutable releases remain unchanged.
- Final deployment backup integrity and 47/47 code hashes verified; protected configuration unchanged.
- PHP 43 tests/109 assertions, static checks, economy/SQL regressions, Flutter analysis and all 166 Flutter tests pass.
- Fresh private Android APK 1.0.0+2 built, signature-verified and updated in place on Android. Cached save/progress/free-spawn checks pass. Live parser/artwork checks pass separately; native release-12 activation was not confirmed.

Details and exact artifact/backup hashes: [Phase 8.5 results](docs/PHASE_8_5_IMPLEMENTATION_RESULTS.md).

## Phase 9 - deployed, 4 December 2026

Stage progression, capped scaling, progressive pack eligibility, deterministic milestones, save v5, HUD feedback and CMS stage editing are implemented and verified. Versioned optional V1 rules preserve historical catalogs and old APKs. Owner-approved migration `20261203172745` and the verified 50-file website are deployed. Hosted Stage Management saved draft 31 and published release 17; every original catalog field and all ten prior releases are preserved. Hosted/anonymous checks and rolled-back publication/rollback pass; public APK downloads remain disabled.

Private Android release 1.0.0+4 built and signature-verified using the existing test certificate; physical Android testing is the owner's next validation. Phase 8.5 native synchronization gap is closed: Android downloaded/cached live release 12 and activated it at the controller boundary using cloned state, with persisted save unchanged. See Phase 9 evidence and the bounded download deadline adjustment.

[Phase 9 implementation/migration report](docs/PHASE_9_IMPLEMENTATION_RESULTS.md). Phase 10 is not authorized.
