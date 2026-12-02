# Bliss Guidance: ListenBrainz

A Lyrion Music Server plugin supplying ListenBrainz artist and recording similarity to compatible Bliss hosts. It is a passive provider: it does not play music or create mixes on its own. Each host must enable it explicitly.

ListenBrainz similarity lookups are **free** and require no subscription, account or API key. By contrast, online similarity lookups through [Bliss Guidance: Last.fm](https://github.com/chrober/lms-guidance-lastfm) require the API key owner's Last.fm Pro subscription. The two services provide different data; ListenBrainz also requires MusicBrainz IDs for its lookups and candidate matching.

Bliss determines eligible local tracks and acoustic similarity; ListenBrainz supplies optional evidence during the host's candidate selection. It cannot introduce remote tracks or override library or repeat restrictions.

> **Development status:** The provider and its host integrations are not yet published. Testing with development builds is in progress; the installation instructions below describe the intended release workflow, not an available package.

## What can I do with it?

### Add related artists and recordings to Bliss selection

Use ListenBrainz relationships as an additional influence when a compatible host chooses music. Artist and recording lookups use MusicBrainz IDs; missing IDs or relationships leave the corresponding guidance neutral.

### Bring another perspective to automatic mixes and playlists

Enable the provider in a compatible host to use ListenBrainz evidence alongside acoustic similarity and other guidance. Integration with [Bliss Mixer Lab](https://github.com/chrober/lms-blissmixer-lab) and [Better Call Bliss](https://github.com/chrober/lms-better-call-bliss) is under development; availability depends on the host build and workflow.

### Keep artist similarities for offline-friendly listening

Build a local artist-similarity library while online. Previously stored artist relationships can be used when the network is unavailable, according to the selected retrieval policy.

## Key features

- Similar artists and recordings from ListenBrainz using MusicBrainz IDs; missing IDs or results provide neutral guidance.
- Configurable artist target share or per-candidate boost, and recording influence.
- Separate SQLite storage for artist relationships, with online-with-cache and offline-preferred modes. Recording results use the separate temporary cache.
- A background library update with progress and storage maintenance controls.

## How it fits into the Bliss ecosystem

| Component | What it contributes | Required? |
| --- | --- | --- |
| [Bliss Mixer](https://github.com/CDrummond/lms-blissmixer) | Acoustic library analysis (`bliss.db`) and base mixing preferences for compatible hosts | Required by host; not by this provider directly |
| [Better Call Bliss](https://github.com/chrober/lms-better-call-bliss) | Playlist and player-queue optimization; ListenBrainz integration is in development | A compatible host build is needed |
| [Bliss Mixer Lab](https://github.com/chrober/lms-blissmixer-lab) | Experimental **Bliss (Lab)** Don't Stop the Music mixes; ListenBrainz integration is in development | A compatible host build is needed |
| [Library Signals](https://github.com/chrober/lms-guidance-library-signals) | Optional play-count, last-played and library-age guidance | No |
| [Last.fm Guidance](https://github.com/chrober/lms-guidance-lastfm) | Separate optional similar-track and similar-artist guidance | No |
| **ListenBrainz Guidance** | Similar-artist and similar-recording evidence | This plugin |

Install and enable this provider in Lyrion, then enable it separately in the settings of [Bliss Mixer Lab](https://github.com/chrober/lms-blissmixer-lab) and/or [Better Call Bliss](https://github.com/chrober/lms-better-call-bliss). These host integrations are under development and require corresponding compatible builds. No ListenBrainz account or API key is required for similarity lookups.

## Requirements

- **Lyrion Music Server:** The development plugin declares Lyrion 8.5 or later; the integration is being tested on a Lyrion server. The declared minimum does not mean every compatible version has been tested.
- **Compatible host:** A Better Call Bliss or Bliss Mixer Lab build supporting this provider. Published host versions may not yet include the integration.
- **MusicBrainz IDs:** Artist lookups and candidate matching require artist MBIDs; recording lookups and matching require recording MBIDs. If an ID is missing, that channel cannot contribute for the affected lookup or candidate. Bliss and other enabled guidance can still be used.
- **Native binary:** A compatible `bliss-guidance-listenbrainz` executable. Release packaging and platform coverage still need verification.
- **Network access:** Needed to fetch relationships not already available locally. Previously stored artist relationships may also be used offline with **Offline preferred**.

## Installation

An official release is not available yet. Once published, the intended installation is:

1. Install and configure a compatible Bliss host.
2. Add the [chrober Lyrion plugin repository](https://github.com/chrober/lms-plugins) in **LMS Settings > Plugins**.
3. Install **Bliss Guidance: ListenBrainz** and restart Lyrion if requested.
4. Configure provider defaults, then enable the provider in the host's settings.

## Getting started

1. Review the provider's default artist and recording guidance settings.
2. Enable ListenBrainz in your compatible host and review any host-specific overrides.
3. Start a supported Bliss mix or optimization. ListenBrainz is one influence among others, not a guarantee that a particular artist or track will be selected.

## Optional: keep artist similarities for offline listening

On the provider settings page, choose the artist-storage scope, result limit and refresh policy, then start **Update offline ListenBrainz library**. The update collects relationships for eligible library artists with MusicBrainz IDs and reports progress. Select **Offline preferred** to allow previously stored artist data to be used if an online lookup fails.

- The SQLite graph stores **artist** relationships. Recording results use a separate short-lived cache; do not assume recording similarities will be available offline.
- **Offline preferred** is not strict offline-only: missing or stale data may still be requested online.
- Leaving the per-artist storage limit empty retains all results returned by the service; it does not guarantee that the service returns an unlimited number of results.
- Graph maintenance controls can clean up or delete stored data. Review confirmation prompts before proceeding.

## Configuration and limitations

- Provider settings supply defaults; compatible hosts can enable the provider and override supported policies independently.
- ListenBrainz data may be unavailable, incomplete, or lack usable MusicBrainz IDs. The host can continue without that evidence.
- The local artist graph is optional and separate from the Last.fm provider's database. Providers can coexist, subject to host support.
- Host behavior, offline maintenance, packaging and cross-platform support require further release verification.

## Technical details

The native implementation is [`bliss-guidance-listenbrainz`](https://github.com/chrober/bliss-guidance-listenbrainz). The common protocol is [`bliss-playlist-guidance-spi`](https://github.com/chrober/bliss-playlist-guidance-spi), and Lyrion provider conventions are documented in [`lms-bliss-guidance-provider-kit`](https://github.com/chrober/lms-bliss-guidance-provider-kit).

### Architecture

```mermaid
flowchart LR
    Host["Compatible Bliss host"] --> Plugin["ListenBrainz Lyrion provider"]
    Host --> Native["Native ListenBrainz provider"]
    Plugin --> Native
    Native --> API["ListenBrainz service"]
    Native --> Graph["listenbrainz-guidance.sqlite: artist graph"]
    Native --> Cache["listenbrainz-guidance-v1.json: temporary cache"]
```

```mermaid
sequenceDiagram
    participant H as Bliss host
    participant P as Lyrion provider
    participant N as Native provider
    participant L as ListenBrainz
    participant D as Local graph and cache
    H->>P: Discover provider and resolve settings
    P-->>H: Trusted native configuration
    H->>N: Prepare with anchors and settings
    N->>D: Read cached artist and recording information
    N->>L: Request missing or stale relationships when needed
    N->>D: Store or queue eligible results for persistence
    H->>N: Score Bliss-qualified candidates
    N-->>H: Advisory signals and diagnostics
    H->>H: Select tracks and enforce constraints
```

## License and credits

GPL-3.0-only; see [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
