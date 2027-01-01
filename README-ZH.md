> **hotkey_manager 基于 [nativeapi](https://github.com/libnativeapi/nativeapi) 构建**——它是统一的
> C++ 核心库（[libnativeapi/nativeapi](https://github.com/libnativeapi/nativeapi)）的 Flutter 绑定，macOS、Windows、Linux
> 共用同一套实现。从 0.2.x 升级？请看[从 0.2.x 升级](#从-02x-升级)。

> **问题反馈：** 请统一到 [nativeapi issues](https://github.com/libnativeapi/nativeapi/issues) 提交问题和功能需求，并注明包名、版本、操作系统，附上最小复现示例。

# hotkey_manager

[![pub version][pub-image]][pub-url] [![][discord-image]][discord-url] ![][visits-count-image] 

[pub-image]: https://img.shields.io/pub/v/hotkey_manager.svg
[pub-url]: https://pub.dev/packages/hotkey_manager

[discord-image]: https://img.shields.io/discord/884679008049037342.svg
[discord-url]: https://discord.gg/zPa6EZ2jqb

[visits-count-image]: https://img.shields.io/badge/dynamic/json?label=Visits%20Count&query=value&url=https://api.countapi.xyz/hit/leanflutter.hotkey_manager/visits

这个插件支持 Flutter 桌面应用的系统和应用内快捷键，以及 Android 应用的应用内硬件键盘快捷键。

---

[English](./README.md) | 简体中文

---

<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->

- [hotkey_manager](#hotkey_manager)
  - [平台支持](#平台支持)
  - [快速开始](#快速开始)
    - [安装](#安装)
      - [Linux requirements](#linux-requirements)
    - [用法](#用法)
  - [谁在用使用它？](#谁在用使用它)
  - [API](#api)
    - [HotKeyManager](#hotkeymanager)
  - [相关链接](#相关链接)
  - [许可证](#许可证)

<!-- END doctoc generated TOC please keep comment here to allow auto update -->

## nativeapi 迁移

系统快捷键通过 Dart FFI 使用 nativeapi C++ 核心，不再依赖各平台原生插件。
需要 Dart 3.14+、Flutter 3.50+ 和 **nativeapi/cnativeapi 0.6.3+**。
两个依赖均已发布到 pub.dev，无需本地依赖覆盖。

`package:hotkey_manager/native.dart` 单独导出 `ShortcutManager`、`ShortcutOptions`
和快捷键事件，避免与 Flutter 的同名类型冲突。推荐使用
`registerWithOptions` 注册、`addListener` 接收事件，回调会异步送达 Dart isolate。
注销时先调用 `unregisterWithId(shortcut.id)`，再调用 `shortcut.dispose()`；仅释放句柄
不会注销原生快捷键。完整示例见 [英文文档](README.md#native-api) 和 example 应用。

旧 `HotKeyManager`、`HotKey`、录制/展示组件及全局快捷键组件仍可从原入口导入，
也可使用 `package:hotkey_manager/legacy.dart`，历史 JSON 格式继续兼容。
普通应用内快捷键由 Flutter 处理，支持按下和抬起事件；macOS 辅助控制媒体键经由
nativeapi 路由，但已发布的纯 Carbon 版 `nativeapi`/`cnativeapi` 0.6.4 会在生产环境中
拒绝此类注册（详见 [macOS 媒体键](#macos-媒体键)）。
系统快捷键的抬起事件支持 macOS，以及发送释放通知的 Wayland Portal 提供方；
Windows 和 X11 仅支持按下事件。
Android 仅支持应用内硬件键盘快捷键，系统级注册会明确返回错误。
Fn 系统修饰键支持 macOS；CapsLock 支持 macOS 和 X11。Windows 保持旧版忽略
Fn/CapsLock 的行为，Linux 忽略 Fn。旧平台键码继续覆盖国际键、小键盘键、Windows/Linux
媒体键以及 macOS 全局音量键（Carbon）；
Windows 系统快捷键保留原生长按连发策略。无法映射的键位会抛出 `PlatformException`。
Linux 支持 X11（含 XWayland），也支持通过 GlobalShortcuts Portal 注册原生 Wayland 快捷键。
Wayland 请使用 `await hotKeyManager.register(...)` 等待桌面结果，最终组合键由桌面决定；注销、组件销毁和热重启清理
会取消尚未完成的请求。

原 `HotKeyManagerPlatform` 和 `MethodChannelHotKeyManager` 接口及平台替换能力继续保留，
默认实现使用 nativeapi。`registeredHotKeyList` 保持实时列表；
同一 identifier 重复注册时，未重传的回调继续保留；不同 identifier 注册相同组合键会共享原生注册，
并分别收到事件。`hotKeyManager.unregisterAll()` 只清理本包快捷键（含热重启遗留），
不会影响直接通过 `ShortcutManager` 注册的快捷键。

## 平台支持

| Linux | macOS | Windows | Android |
| :---: | :---: | :-----: | :-----: |
| ✔️ | ✔️ | ✔️ | 仅应用内 |

## 快速开始

### 安装

在 `pubspec.yaml` 中添加已发布的依赖：

```yaml
dependencies:
  hotkey_manager: ^0.4.0
```

#### 从 0.2.x 升级

继续使用 `package:hotkey_manager/hotkey_manager.dart` 导入即可，原有 HotKey
模型、方法、组件和 JSON 格式保持兼容。0.3.0 需要 Dart 3.13+、Flutter 3.47+，
并使用已发布的 nativeapi 0.5.6+ 依赖。

#### Linux requirements

原生 Wayland 需要运行中的桌面会话和支持 `org.freedesktop.portal.GlobalShortcuts`
的提供方；仅安装通用 Portal 软件包不够。非沙箱应用还需安装与 GTK 应用 ID 同名的
`.desktop` 文件。桌面不支持、权限拒绝或应用身份无效时会返回 `PlatformException`。

```bash
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libx11-dev libxi-dev
```

### 用法

```dart
import 'package:hotkey_manager/hotkey_manager.dart';

void main() async {
  // 必须加上这一行。
  WidgetsFlutterBinding.ensureInitialized();
  // 清理热重启后遗留的原生注册。
  await hotKeyManager.unregisterAll();

  runApp(MyApp());
}
```

注册/卸载一个系统/应用范围的热键。

```dart
// ⌥ + Q
HotKey _hotKey = HotKey(
  key: PhysicalKeyboardKey.keyQ,
  modifiers: [HotKeyModifier.alt],
  // 设置热键范围（默认为 HotKeyScope.system）
  scope: HotKeyScope.inapp, // 设置为应用范围的热键。
);
await hotKeyManager.register(
  _hotKey,
  keyDownHandler: (hotKey) {
    print('onKeyDown+${hotKey.toJson()}');
  },
  // 系统抬起事件支持 macOS 和提供释放通知的 Wayland Portal；应用内快捷键支持抬起事件。
  keyUpHandler: (hotKey){
    print('onKeyUp+${hotKey.toJson()}');
  } ,
);

await hotKeyManager.unregister(_hotKey);

await hotKeyManager.unregisterAll();
```

使用 `HotKeyRecorder` 小部件帮助您录制一个热键。

```dart
HotKeyRecorder(
  onHotKeyRecorded: (hotKey) {
    _hotKey = hotKey;
    setState(() {});
  },
),
```

> 请看这个插件的示例应用，以了解完整的例子。

## 谁在用使用它？

- [Airclap](https://airclap.app/) - 任何文件，任意设备，随意发送。简单好用的跨平台高速文件传输APP。
- [AuthPass](https://authpass.app/) - 基于Flutter的密码管理器，适用于所有平台。兼容Keepass 2.x（kdbx 3.x）。
- [Biyi (比译)](https://biyidev.com/) - 一个便捷的翻译和词典应用程序。

## API

### HotKeyManager

| Method        | Description                       | Linux | macOS | Windows |
| ------------- | --------------------------------- | ----- | ----- | ------- |
| register      | 注册一个系统/应用范围的热键。     | ✔️     | ✔️     | ✔️       |
| unregister    | 取消注册一个系统/应用范围的热键。 | ✔️     | ✔️     | ✔️       |
| unregisterAll | 取消注册全部系统/应用范围的热键。 | ✔️     | ✔️     | ✔️       |

### macOS 媒体键

> **已发布 `nativeapi` / `cnativeapi` 0.6.4 兼容性限制：**
> `nativeapi-core` 提交 `25ce363c` 有意移除了 `CGEventTap` / `IOHID`，仅保留
> Carbon 作为 macOS 快捷键后端。因此，已发布的 `nativeapi` / `cnativeapi` **0.6.4**
> （满足 `^0.6.3` 约束）会在生产环境中拒绝 macOS 辅助控制媒体键注册（例如
> `NativeMediaKey16`）。

在已发布的 `nativeapi` / `cnativeapi` 0.6.4 下，macOS 的实际行为按作用域与按键类型区分：

- **全局（`HotKeyScope.system`）媒体键**（物理/逻辑 `mediaPlayPause`，以及上一曲/下一曲、快进/快退、亮度、弹出键）：路由至 `nativeapi` 的媒体键标识（如 `MediaPlayPause`），纯 Carbon 后端不支持，注册会抛出 `PlatformException(code: 'register_failed')`。
- **应用内（`HotKeyScope.inapp`）媒体键与应用内音量键**（上述媒体键以及 `audioVolumeUp` / `audioVolumeDown` / `audioVolumeMute`）：macOS 辅助控制事件不会进入 Flutter `HardwareKeyboard`，因此 `hotkey_manager` 会将其作为 `NativeMediaKey*`（如 Play/Pause 对应 `NativeMediaKey16`，音量键对应 `NativeMediaKey0`/`1`/`7`）交给 `nativeapi`；已发布的 `0.6.4` 会在生产环境中拒绝注册并抛出 `PlatformException(code: 'register_failed')`。
- **全局（`HotKeyScope.system`）音量键**（`audioVolumeUp`、`audioVolumeDown`、`audioVolumeMute`）：保留原有 Carbon 键码（`NativeKey72`、`NativeKey73`、`NativeKey74`），与普通 Carbon 全局快捷键一样继续可用。

媒体键注册失败时仅抛出 `PlatformException`，不会导致应用崩溃，也不会污染
`registeredHotKeyList`、已有快捷键或泄漏回调/原生监听器；当后端重新支持 macOS 媒体键时可正常重试注册。普通非媒体应用内快捷键仍由 Flutter `HardwareKeyboard` 处理。

## 相关链接

- [nativeapi](https://github.com/libnativeapi/nativeapi)
- [nativeapi C++ core](https://github.com/libnativeapi/nativeapi-core)

## 许可证

[MIT](./LICENSE)
