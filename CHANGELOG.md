# Changelog

## 0.2.0

- Provide ListenBrainz similarity guidance through SPIv3.
- Include structured explanations for similarity observations.

## 0.1.1

- Retain WARN as the default plugin log level.

## 0.3.10

- Defer local-only artist persistence when library membership is unavailable,
  and resume safely after a library scan or server restart.
- Count queued observations against the retained-data limit and report their
  persistence through the existing logging mechanism.
- Bundle native provider 0.2.7.

## 0.3.9

- Keep Last.fm connection settings on the provider settings page.

## 0.3.8

- Add German translations for the provider settings and status text.
- Size optional artist-limit and refresh fields to fit localized placeholders and values.

## 0.3.7

- Bundle native provider 0.2.6 with updated third-party notices.

## 0.3.6

- Replace idle persistence-report polling with event-driven local notifications,
  retaining report recovery and existing log messages.
- Fix the plugin shutdown warning and bundle native provider 0.2.5.

## 0.3.5

- Bundle native provider 0.2.4 and distribute version-specific source and
  third-party license material with the release.

## 0.3.4 - 2026-10-31

- Use fresh offline data immediately; fetch missing or stale data online for the
  current request, with stale artist data as a fallback if the lookup fails.
- Persist fetched guidance independently after returning it, report background
  persistence failures, and log preparation timings.
- Bundle native `bliss-guidance-lastfm` 0.2.3.

## 0.3.3 - 2026-10-29

- Allow direct Last.fm guidance and offline graph maintenance to use the custom
  API key saved in LastMix, without copying it or requiring a shared secret.
- Keep the LastMix and API Key acquisition choices separate and retain the
  existing provider-owned key as the default.

## 0.3.2 - 2026-10-29

- Clean up out-of-scope artist queries and orphaned artist records when the
  stored artist scope is limited to the Lyrion library.
- Show progress during cleanup and improve handling of concurrent database
  writers.
- Bundle native `bliss-guidance-lastfm` 0.2.2.

## 0.3.1 - 2026-10-27

- Refresh Lyrion artist membership in the background after direct artist lookups,
  independently of the host, without starting a bulk Last.fm update.
- Check current library membership before persisting local-only results, while
  running the full reconciliation at low CPU priority on Unix systems.
- Bundle native `bliss-guidance-lastfm` 0.2.1.

## 0.3.0 - 2026-10-27

- Add a versioned, MBID-first SQLite artist-similarity graph for the API-key
  source, with read-through updates, freshness validators, migration,
  configurable result limits and storage scope. Track results remain in the
  separate expiring JSON cache.
- Add an API-key-only background library-artist update with live status,
  pause/resume, cancellation, compaction and confirmed deletion on the provider
  settings page.
- Keep LastMix artifact acquisition isolated from every graph path and reject
  pre-graph native binaries only when API Key behavior is selected.
- Count unique resolved library artists consistently in scan progress and
  coverage, without merging distinct MBIDs, and label an empty result limit
  as unlimited.
- Count retained Last.fm cache values without JSON formatting and expire old
  track-cache entries before accounting. Include targeted artist cleanup and
  configurable freshness and storage controls.

## 0.2.3 - 2026-10-17

- Bundle native `bliss-guidance-lastfm` 0.1.3 with direct and artifact
  acquisition plus the Last.fm track and artist policies used by the hosts.
- Reject stale native binaries that do not publish the required acquisition
  modes and channel-policy capabilities, instead of failing during a mix.
- Keep the packaged native release in one tracked pin so future provider
  releases cannot silently fall back to an obsolete binary.

## 0.2.2 - 2026-10-16

- Allow each compatible host to save its own LastMix/API Key source override
  while keeping the API key itself private to this provider.
- Relay structured native-provider warning, information, and debug events
  through the provider-owned `plugin.guidancelastfm` Lyrion log category.
- Report Last.fm track and artist lookup requests, cache or fresh-result counts,
  tolerated failures, preparation summaries, and scoring coverage while
  preserving API-key redaction.
- Pass the effective Lyrion log level to the native provider so detailed JSON
  and result diagnostics are emitted only at debug level.
- Support both acquisition choices through the same provider contract:
  LastMix supplies a resolved artifact, while API Key mode performs bounded,
  cache-backed native acquisition during `prepare` and keeps scoring
  network-free.

