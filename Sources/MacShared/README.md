# MacShared

Swift files compiled **only** into the native macOS `Shared` framework (`Mac/project.yml`, listed in
`Mac/shared-extra-sources.txt`); upstream's Xcode project never sees them.

They declare Mac stand-ins for iOS-only SDK types the shared code names (CoreMotion's activity,
pedometer and altimeter classes, `AVAudioSession`). A type declared in the `Shared` module shadows
the SDK's unavailable one of the same name, so upstream's sensor code compiles unchanged and reports
the sensor as unavailable on a Mac (no motion coprocessor or barometer). Where a Mac has a real
equivalent, the stand-in implements it (e.g. the audio route from CoreAudio).
