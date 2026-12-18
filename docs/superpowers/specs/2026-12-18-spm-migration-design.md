# Swift Package Manager Migration Design

## Goal

Move `@fintecsystems/xs2a-react-native` to Swift Package Manager for iOS in a
breaking 4.0.0 release. Make the library and example app SPM-only while
preserving the existing JavaScript API and native view/module behavior.

## Decisions

- Require React Native `>=0.89.0` and upgrade the example/workspace and
  React-Native-coupled tooling to 0.89.
- Remove the library CocoaPods podspec and the example Podfile. This is a
  breaking release; do not retain CocoaPods as a distribution path.
- Add a hand-authored `Package.swift` at the npm package root. Include it in the
  package's `files` allowlist so RN SPM autolinking can consume it after npm
  installation.
- The Swift package builds the existing sources under `ios/`, depends on the
  React Native SPM products required by the wrapper, and pins
  `FinTecSystems/xs2a-ios` exactly to 2.3.4.
- Keep the iOS deployment target at 15.1. Do not migrate the wrapper to
  Fabric/TurboModules or change its JavaScript/native behavior.
- Apply the RN 0.89 Swift nullability fix to `constantsToExport()`.
- Convert the example Xcode project with React Native's `spm add --deintegrate`
  flow, then remove the retained Podfile as explicitly requested. Disable
  automatic CocoaPods installation.
- Replace CI's CocoaPods installation/cache with SPM setup and iOS build
  validation. Keep Android and JavaScript checks, making only Android changes
  required to keep the RN 0.89 example build working.
- Update installation and breaking-change documentation. Do not publish a
  release as part of this work.

## Rationale and constraints

The upstream XS2A iOS SDK already ships a Swift package manifest at 2.3.4.
That manifest exposes the `XS2AiOS` dynamic library, processes its resources,
and declares its SwiftPM dependencies. The wrapper currently has no
`Package.swift`, so RN SPM setup cannot autolink it until the manifest ships in
the npm tarball.

React Native 0.89 uses SPM by default for newly initialized projects, but
existing apps require explicit conversion. RN's SPM documentation still marks
the integration as preview and not recommended for production; this risk is
accepted for this migration.

## Validation

- Check `npm pack --dry-run` includes `Package.swift` and excludes the removed
  podspec.
- Resolve and build the example iOS app through SPM from a clean setup; verify
  the dynamic XS2AiOS framework and resources are present at runtime.
- Run the repository's Android build, JavaScript tests, lint, and typecheck.
- Verify the README reflects the 4.0.0 SPM-only installation path.
