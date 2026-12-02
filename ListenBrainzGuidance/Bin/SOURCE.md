# Native binaries

Release packaging places platform-specific `bliss-guidance-listenbrainz` binaries in
this directory. They are built by the
[bliss-guidance-listenbrainz](https://github.com/chrober/bliss-guidance-listenbrainz)
repository and are intentionally not committed here.

`NATIVE_RELEASE` pins the native release consumed by the plugin packaging
workflow. A workflow-dispatch input may override that pin explicitly.
