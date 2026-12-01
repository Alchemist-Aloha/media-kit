English | [中文](README_zh.md)

## Overview

This is a fork of [Predidit/media-kit](https://github.com/Predidit/media-kit), which itself is a fork of [media-kit/media-kit](https://github.com/media-kit/media-kit).

### Changes from upstream (`Predidit/media-kit`)

- **WebAssembly (`dart2wasm`) support**: Migrated the web backend from `dart:html` / `dart:js` to `package:web` and `dart:js_interop` so both `dart2js` and `dart2wasm` builds work.
- **Web seeking fix**: Report playback positions before `Media.start` instead of clamping to it when seeking earlier than the initial start/resume position.
- **Background `VideoController` initialization**: Initialize background video controllers without waiting for Flutter frames.
- **Cherry-picked fixes & features from `media-kit/media-kit`**: Added the track `default` property (`#1299`), fixed native playlist updates in certain scenarios, and defaulted Linux video output resolution to zeros.
- **Dependency updates**: Updated `xml` (`^7.0.0`) and relaxed `wakelock_plus` (`^1.3.3`) version constraints for broader ecosystem compatibility.

### Inherited from `Predidit/media-kit`

1. Heuristic ad blocking from @0Chencc — enable in `PlayerConfiguration` to automatically skip inserted TS ad segments in HLS video streams.
2. Bundled prebuilt `libmpv2.so` on Linux to remove the dependency on system mpv.
3. Native D3D11 renderer on Windows, rendering through mpv's `gpu-next` (`libplacebo`) by default for zero-copy hardware-accelerated rendering without depending on ANGLE.
4. Triple-buffering implementation simulating a Vulkan swapchain on Linux to minimize black screens or flickering caused by poor Linux OpenGL drivers.
5. Merged out-of-tree FFmpeg patches from [avbuild](https://github.com/wang-bin/avbuild) to play non-standard video streams that upstream [media-kit](https://github.com/media-kit/media-kit) cannot play, but [video_player](https://pub.dev/packages/video_player) can.
6. Updated mpv version with optimized binary sizes.

## Usage

Requires Dart 3.10 / Flutter 3.38 or newer. Only the core package and the optional video rendering package are needed:

```yaml
dependencies:
  media_kit:
    git:
      url: https://github.com/Alchemist-Aloha/media-kit.git
      ref: main
      path: ./media_kit
  media_kit_video:
    git:
      url: https://github.com/Alchemist-Aloha/media-kit.git
      ref: main
      path: ./media_kit_video
```

Both packages should use the same Git branch or commit; pin `ref` to a specific commit when releasing an app.
The core package's Dart build hook automatically downloads, verifies, caches, and bundles mpv, FFmpeg, and supporting libraries for the target platform.
Audio-only apps only need `media_kit` and use the same audio/video binaries by default.

See [Native Assets & Migration Guide](media_kit/doc/native_assets.md) and [Native Event Loop Lifecycle](media_kit/doc/native_event_loop.md).
