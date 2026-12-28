# Puzzles for macOS

A signed and notarized macOS app of [Simon Tatham's Portable Puzzle Collection](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/), a set of small one-player logic puzzles.
It runs natively on both Intel and Apple Silicon Macs.

The puzzles are Simon Tatham's work and that of the collection's contributors.
This repository tracks the upstream source and packages it for macOS.

## Install

Download the DMG from the [latest release](https://github.com/nickvigilante/puzzles/releases/latest), open it, and drag Puzzles to Applications.

Or install it with Homebrew:

```sh
brew install --cask nickvigilante/tap/sgt-puzzles
```

## Build from source

You need the Xcode command line tools, CMake and Halibut:

```sh
brew install cmake halibut
git remote add upstream https://git.tartarus.org/simon/puzzles.git
git fetch upstream
./build.sh
```

The app is written to `build/cmake/Puzzles.app`.
The `upstream` remote is used to work out the version number.

See [README](README) for the upstream instructions, including other platforms.

## Release

Pushing a `v*` tag builds, signs, notarizes and publishes a release, then updates the Homebrew cask.
`release.sh` does the same build, signing and notarization on your own Mac.

## Upstream updates

A weekly workflow opens an issue when the upstream source has new commits.
`./sync-upstream.sh` merges them; try `./sync-upstream.sh --dry-run` first.

## License

The puzzle collection, including changes made here to its source files, is under the MIT license of the upstream project: see [LICENCE](LICENCE).

The macOS packaging added by this repository (`build.sh`, `release.sh`, `update-tap.sh`, `sync-upstream.sh`, `osx/make-icon.swift`, `Casks/` and `.github/`) is licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in the packaging by you, as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
