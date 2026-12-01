[English](README.md) | 中文

## 概述

这是 [Predidit/media-kit](https://github.com/Predidit/media-kit) 的一个分支（上游为 [media-kit/media-kit](https://github.com/media-kit/media-kit)）。

### 相对上游（`Predidit/media-kit`）的改动

- **WebAssembly (`dart2wasm`) 支持**：将 Web 后端从 `dart:html` / `dart:js` 迁移至 `package:web` 和 `dart:js_interop`，同时支持 `dart2js` 与 `dart2wasm` 构建。
- **Web 进度跳转修复**：修复 Web 播放器将播放位置强制限制在 `Media.start` 之后的问题，允许向前跳转到起始/续播位置之前。
- **后台 `VideoController` 初始化**：后台视频控制器初始化时不再等待 Flutter 渲染帧。
- **合入自 `media-kit/media-kit` 的修复与特性**：新增轨道 `default` 属性（`#1299`），修复特定场景下原生播放列表更新异常的问题，以及修复 Linux 视频输出默认分辨率初始化。
- **依赖版本更新**：更新 `xml`（`^7.0.0`）并放宽 `wakelock_plus`（`^1.3.3`）的版本约束以兼容更新的依赖生态。

### 继承自 `Predidit/media-kit` 的特性

1. 来自 @0Chencc 的启发式广告屏蔽功能，在 `PlayerConfiguration` 中启用可自动跳过 HLS 视频流中插入的 TS 广告片段。
2. Linux 平台捆绑预构建 `libmpv2.so` 以摆脱对系统 mpv 的依赖。
3. Windows 平台原生支持 D3D11 渲染器，默认通过 mpv 的 `gpu-next` (`libplacebo`) 渲染，支持零拷贝硬件加速渲染，并摆脱对 ANGLE 的依赖。
4. Linux 平台使用模拟 Vulkan 交换链的三重缓冲实现以尽量避免 Linux 平台糟糕的 OpenGL 驱动导致的黑屏或闪烁行为。
5. 合并来自 [avbuild](https://github.com/wang-bin/avbuild) 的 FFmpeg 树外补丁。可以播放原版 [media-kit](https://github.com/media-kit/media-kit) 无法播放，但 [video_player](https://pub.dev/packages/video_player) 可以播放的非标准视频流。
6. 更新的 mpv 版本并优化二进制大小。

## 使用

需要 Dart 3.10 / Flutter 3.38 或更新版本。仅需核心包和可选的视频渲染包：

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

两个包应使用相同的 Git 分支或提交；发布应用时可将 `ref` 固定到具体提交。
核心包的 Dart 构建钩子统一下载、校验、缓存和打包当前目标平台的 mpv、FFmpeg 及附属库。
音频应用只需 `media_kit`，默认使用同一套音视频二进制。

参见 [原生构建与迁移说明](media_kit/doc/native_assets.md) 和 [事件循环生命周期](media_kit/doc/native_event_loop.md)。
