---
name: github-build-dmg
description: Build a macOS application from a GitHub repository and produce a distributable .dmg.
disable-model-invocation: false
---

GitHub macOS DMG Builder

Purpose

Build a macOS application from a GitHub repository and produce a distributable .dmg.

The agent should inspect the repository first and adapt to the project’s existing build system rather than assuming a particular project structure.

The primary outcome is:

GitHub repository → macOS .app → .dmg

The agent should handle Swift/Xcode projects, Swift Package Manager projects, and other macOS build systems when their tooling is present.

⸻

Core Workflow

1. Inspect the repository

Before changing anything:

* Check the repository status.
* Inspect README, CONTRIBUTING, build scripts, Makefiles, Package.swift, .xcodeproj, .xcworkspace, and CI workflows.
* Identify the macOS application target.
* Determine the minimum macOS deployment target.
* Determine whether the project supports Intel (x86_64), Apple Silicon (arm64), or both.
* Look for existing release/package scripts.
* Check whether the repository already contains DMG, packaging, signing, or notarization logic.

Do not rewrite the project’s build system if an existing release workflow can be reused.

⸻

2. Determine the build configuration

Prefer the repository’s documented release configuration.

For Xcode projects:

* Locate the correct .xcodeproj or .xcworkspace.
* Identify the macOS scheme.
* Confirm the scheme is shared if required for command-line builds.
* Prefer xcodebuild over opening Xcode interactively.
* Use Release unless the repository specifies another release configuration.

Determine the appropriate architecture:

* arm64 for Apple Silicon.
* x86_64 for Intel.
* universal / arm64 x86_64 when the project supports both.

If the user’s machine is Intel, do not silently attempt an Apple-Silicon-only build unless the repository explicitly requires it.

⸻

3. Resolve dependencies

Use the project’s existing dependency system.

Examples:

* Swift Package Manager → resolve/package dependencies through Xcode or SwiftPM.
* CocoaPods → use the repository’s Podfile/workflow.
* Carthage → use its existing configuration.
* Homebrew dependencies → verify required tools are installed.

Do not upgrade dependencies merely because newer versions exist.

If a dependency prevents the build, diagnose the actual failure before modifying dependency versions.

⸻

4. Build the .app

Build using the project’s real release configuration.

For Xcode projects, prefer a command equivalent to:

xcodebuild \
  -project "Project.xcodeproj" \
  -scheme "App" \
  -configuration Release \
  -destination "platform=macOS" \
  -derivedDataPath build/DerivedData \
  build

Adapt the command to the actual project.

Locate the resulting .app rather than assuming its path.

Verify that:

* the .app exists;
* the executable exists;
* the executable architecture is correct;
* the bundle identifier is present;
* the application can be launched when practical.

Use tools such as:

file "App.app/Contents/MacOS/App"

and:

otool -L "App.app/Contents/MacOS/App"

when useful.

⸻

Architecture Handling

Determine architecture before packaging.

For a universal build, verify both architectures:

lipo -info "App.app/Contents/MacOS/App"

A valid universal application should report both:

arm64
x86_64

If only one architecture is available, clearly report that fact.

Do not falsely label an architecture-specific build as universal.

⸻

Code Signing

Inspect the repository and environment for signing configuration.

Possible states:

Signed build

If valid Apple signing identities are available, preserve the project’s existing signing configuration.

Verify with:

codesign --verify --deep --strict --verbose=2 "App.app"

and:

codesign -dv --verbose=4 "App.app"

Unsigned build

If signing credentials are unavailable, produce an unsigned .app/.dmg when technically possible.

Do not invent certificates, provisioning profiles, Team IDs, or signing identities.

An unsigned build is acceptable when the user’s goal is local distribution/testing.

Clearly report:

* signed vs unsigned;
* signing identity if applicable;
* whether notarization was performed.

⸻

DMG Creation

Create a clean distributable DMG.

Preferred layout:

MyApp.dmg
└── MyApp.app
    └── Applications

When appropriate, create a temporary staging directory containing:

MyApp.app
Applications → /Applications

Then create the DMG using an installed macOS packaging utility.

A simple fallback is:

hdiutil create \
  -volname "MyApp" \
  -srcfolder "staging" \
  -ov \
  -format UDZO \
  "MyApp.dmg"

Use the project’s existing DMG tooling if it already has one.

⸻

DMG Verification

After creating the DMG:

Verify that the file exists and is non-empty.

Inspect it:

hdiutil imageinfo "MyApp.dmg"

Attach it temporarily when practical:

hdiutil attach "MyApp.dmg"

Verify the expected .app exists inside the mounted image.

Then detach it:

hdiutil detach "/Volumes/MyApp"

Do not leave temporary DMG mounts behind.

⸻

Release Artifacts

Place final artifacts in a predictable directory such as:

dist/
├── MyApp.app
└── MyApp.dmg

If the repository already defines a release directory, use it instead.

Do not commit generated artifacts unless the repository’s release workflow explicitly expects them.

⸻

Optional Checksums

When useful, generate:

shasum -a 256 "MyApp.dmg"

and include the checksum alongside the artifact.

⸻

GitHub Release Support

If the user explicitly asks for a GitHub release:

1. Build the application.
2. Verify the .app.
3. Create and verify the .dmg.
4. Generate checksums if appropriate.
5. Inspect Git state.
6. Create the requested release/tag only when explicitly authorized.
7. Upload the DMG only when explicitly authorized.

Never create a GitHub release, tag, commit, or push merely because the build succeeded.

⸻

Failure Handling

When a build fails:

1. Capture the actual error.
2. Determine whether it is caused by:
    * source code;
    * dependency resolution;
    * Xcode/toolchain;
    * architecture incompatibility;
    * deployment target;
    * signing;
    * missing tools;
    * packaging;
    * environment limitations.
3. Fix only problems within the requested scope.
4. Re-run the smallest relevant verification.
5. Do not hide unrelated pre-existing failures.

Do not repeatedly retry an identical failing command without changing the underlying condition.

⸻

Intel Mac Awareness

The agent must explicitly account for Intel Macs.

Before building, determine:

uname -m

If the result is:

x86_64

the agent should recognize that the host is Intel.

Do not assume that every modern macOS dependency or binary supports Intel.

If the project can produce a universal binary, prefer that when appropriate.

If Intel support is impossible because of an upstream dependency or project requirement, report the exact limitation rather than attempting increasingly invasive workarounds.

⸻

Apple Silicon Awareness

For Apple Silicon hosts:

uname -m

will normally report:

arm64

Prefer native arm64 builds unless the project explicitly requires another architecture.

When producing a universal build, verify both architectures before packaging.

⸻

Cleanup

Temporary build directories, mounted DMGs, staging directories, and packaging artifacts should be cleaned up when they are no longer needed.

Never delete user-created files or unrelated repository files.

Preserve existing uncommitted work.

⸻

Final Report

At completion, report:

Build

* Application name
* Version/build number
* macOS deployment target
* Architecture
* Build configuration
* Build status

Signing

* Signed or unsigned
* Signing identity, if applicable
* Notarized or not notarized

Artifacts

* .app location
* .dmg location
* DMG size
* SHA-256 checksum when generated

Verification

* Build command
* Architecture verification
* Code-sign verification when applicable
* DMG verification
* Launch test when performed

Limitations

Explicitly list anything that could not be verified or any environment limitation encountered.

Never claim that an application is “release ready” unless the relevant build and packaging checks actually passed.

⸻

Agent Behavior

The agent should be decisive and execution-focused.

Do not spend the entire task explaining what it intends to do.

Inspect → build → verify → package → verify again → report.

Ask the user only when a missing decision materially changes the resulting artifact, such as:

* which of multiple macOS targets to build;
* whether Intel support is required;
* whether signing credentials should be used;
* whether the user explicitly wants a GitHub release/push.

Otherwise use the repository’s existing conventions and proceed.
