# 测试说明

FFmpeg Studio 1.1.0 的本次验证分为 API/引擎、浏览器界面、目录发布包和单文件便携版。
测试只使用 FFmpeg 合成的演示素材，不包含用户媒体。

## 测试环境

| 项目 | 值 |
|---|---|
| 日期 | 2026-12-25 |
| 系统 | Windows 11 26100 x64 |
| 浏览器 | Microsoft Edge 159（headless + CDP）；普通窗口人工检查 |
| 应用 | FFmpeg Studio 1.1.0 |
| 引擎 | FFmpeg 9.1-essentials_build-www.gyan.dev |
| 运行时 | Node.js 24.19.0 |
| 素材 | FFmpeg `gradients` / `sine` / `testsrc2` 生成的 MP4、MP3、无声 MP4 |

## 1. API 与引擎

在独立的临时数据目录中执行：

- 上传 `demo-gradients.mp4`（8 秒，1280×720，H.264 + AAC）、`demo-audio.mp3`、`no-audio.mp4` 均成功并生成缩略图
- 批量提交 `no-audio.mp4` + `demo-gradients.mp4` 转 MP3：
  - 响应 `jobs` 只包含 1 个音频任务
  - 响应 `skipped` 为 `[{ "inputName": "no-audio.mp4", "reason": "没有音频轨" }]`
  - 音频任务完成，输出 193,581 字节
- `demo-gradients.mp4` 转 720p WebM（VP9 + Opus，CRF 30）完成：
  - 输出 334,751 字节，ffprobe 复核 1280×720
- 剪辑导出 `demo-gradients.mp4`（1–4 秒，1.5× 更快速率，末尾文字水印，H.264 + AAC）完成：
  - 输出 112,826 字节，ffprobe 复核时长 2.0 秒
  - 命令包含 `atempo=1.5000`、`setpts=PTS/1.5` 与 `drawtext`
- `scripts/smoke-test.ps1` 在**干净解压的 1.1.0 发布 ZIP** 中通过：
  - `/api/health` 返回应用 1.1.0、FFmpeg 9.1
  - 首页 HTTP 200
  - `/api/selftest` 通过（本次 249 ms，130,359 字节，H.264 + AAC）

## 2. 浏览器界面

使用 Edge headless 与 CDP，对真实运行的 1.1.0 页面检查：

- 默认浅色主题；右上角切换后变为深色，`localStorage['ffstudio.theme.v1']` 记录选择，刷新后仍为深色，`meta[theme-color]` 同步更新
- 任务详情弹窗：
  - 打开后焦点进入弹窗内的关闭按钮
  - `Shift+Tab` 焦点仍在弹窗内，并循环到最后一个可用控件
  - `Escape` 关闭弹窗，焦点回到原来的任务行
  - 弹窗同时设置 `role="dialog"`、`aria-modal="true"` 和关闭按钮的可读名称
- 任务行和素材卡片支持聚焦后用 Enter 打开；图标按钮带有 `aria-label`
- 390×844 视口下检查工作台、格式转换、剪辑工坊、媒体信息、引擎与设置、任务队列：
  - `document.documentElement.scrollWidth` 与 `innerWidth` 均为 390
  - `.page-enter` 内没有超出视口左右边界的元素
- 1280×800 桌面视口检查工作台、格式转换、剪辑工坊、任务队列、媒体信息、引擎与设置，无遮挡或横向溢出
- 浏览器控制台无未处理异常

文档截图由同一套运行的 1.1.0 页面生成，文件名和任务结果均为合成演示数据。

## 3. 目录发布包

- `scripts/build-release.ps1` 从 1.1.0 源码树生成 ZIP 与 `.sha256`
- 重新解压 ZIP 到全新目录，使用包内 `runtime\node.exe` 启动，`smoke-test.ps1` PASS
- 在该干净发布目录上传合成的 `demo-gradients.mp4` 并转换为 WebM 完成，输出 334,751 字节
- 发布包只包含源码、文档、运行所需二进制与空的 `data\README.txt`
- 包内不含 `data\server.json`、`data\uploads`、`data\jobs`、`data\outputs`、`data\thumbs`、`data\media`、`data\temp`

## 4. 单文件便携版

- `portable/build-portable.ps1` 从同一份 1.1.0 源码生成净化 payload，并用 .NET Framework 4.8 的 `csc.exe` 编译 `portable/Launcher.cs`
- 资源版本为 1.1.0.0，便携版互斥量已升级到 1.1.0，可与旧 1.0.1 并行检查
- 清空 `%LOCALAPPDATA%\FFmpegStudio\app-1.1.0` 后首次启动约 6.76 秒，解压并启动内置服务
- 第二次启动约 0.32 秒，复用已运行实例
- `/api/health` 返回应用 1.1.0、FFmpeg 9.1
- `/api/selftest` 通过：297 ms，130,359 字节
- 新界面样式已随 payload 生效；用户数据继续保存在 `%LOCALAPPDATA%\FFmpegStudio\data`，不混入 EXE

## 5. 已知边界

- 硬件加速按钮状态只表示 FFmpeg 编译了对应接口，实际是否可用取决于显卡、驱动和会话
- 默认任务并发为 1，可通过 `FFSTUDIO_CONCURRENCY` 调整到 1–3
- 界面无多轨时间线、实时滤镜画面合成或字幕轨道编辑；当前仍以“源素材预览 + 导出后处理”为主
- 便携版未做商业代码签名，SmartScreen 可能提示

## 复现

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup-deps.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\smoke-test.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\build-release.ps1
powershell -ExecutionPolicy Bypass -File .\portable\build-portable.ps1
```

或直接：

```powershell
.\Start.bat
```

然后访问 `http://127.0.0.1:4318`。

## 说明

- 性能数字来自上述测试机，不代表所有设备。
- 测试输出和演示数据只放在临时目录，不进入源码仓库或发布资产。
