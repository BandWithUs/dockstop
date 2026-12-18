# Contributing to DockStop

Open an issue before starting a substantial change. In a pull request, explain
the problem and summarize build, test and runtime evidence separately. Follow
the [source build guide](docs/BUILDING.md) and run `swift test -c release`
and `scripts/build-dev.sh` on macOS. Use a development install rather than
replacing an existing DockStop or DockStay build.

Preserve the Dock-process-specific `CGEvent.tapCreateForPid` filter for
`com.apple.dock` and `.mouseMoved` only. Do not add global suppression,
cursor movement, telemetry, or permission workarounds. For changes affecting
live filtering, use the [physical Mac checklist](docs/ACCEPTANCE-CHECKLIST.md)
with the menu closed; mark checks pending if you cannot run them.

Do not commit signing material, credentials, generated binaries or private
diagnostics. Do not publish or notarize as part of PR verification. The
[MIT license](LICENSE) text is provisional until the maintainer confirms the
copyright year, holder and final licensing decision.
