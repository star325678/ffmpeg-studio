# 测试说明

FFmpeg Studio 1.2.0 的本次验证分为输出大小预估、FFmpeg 引擎热更新、浏览器界面和发布包。
测试只使用 FFmpeg 合成的演示素材，不包含用户媒体。

## 测试环境

| 项目 | 值 |
|---|---|
| 日期 | 2026-12-26 |
| 系统 | Windows 11 26100 x64 |
| 浏览器 | Microsoft Edge 159（headless 1280×800 / 390×844 + CDP） |
| 应用 | FFmpeg Studio 1.2.0 |
| 便携包引擎 | FFmpeg 9.1-essentials_build-www.gyan.dev |
| 运行时 | Node.js 24.19.0 |
| 素材 | FFmpeg `gradients` + `sine` 合成的 8 秒 1280×720 H.264+AAC MP4（约 0.94 MB） |

## 1. 输出大小预估

在独立数据目录用同一段素材比较 `/api/preview` 的 `estimate.bytes` 与实际导出：

| 配置 | 预估值 | 实际导出 | 预估/实际 |
|---|---:|---:|---:|
| 剪辑 MP4，8 秒，CRF 20，音量 1 | 1.35 MiB | 1.41 MiB | 0.95 |
| 剪辑 MP4，1–5 秒，1.5×，CRF 23，文字水印 | 0.48 MiB | 0.40 MiB | 1.20 |
| 剪辑 MP4，缩到 1280×720，CRF 28 | 0.65 MiB | 0.68 MiB | 0.96 |
| 剪辑 GIF，4 秒，12 fps，640 宽 | 5.39 MiB | 5.69 MiB | 0.95 |
| 剪辑 MP3，4 秒，192 kbps | 0.09 MiB | 0.09 MiB | 0.99 |
| 转换 WebM，1280×720，CRF 30 | 0.47 MiB | 0.39 MiB | 1.22 |
| 转换 MP4，目标码率 4000 kbps | 4.05 MiB | 4.01 MiB | 1.01 |

- 七个任务全部 `completed`，估计值取自该素材、该组参数；不同内容的压缩率不同，不能当作承诺值。
- 浏览器中把剪辑 CRF 从 20 调到 30，估算显示从约 1.3 MB 变为 567.7 KB，同时命令预览同步更新。
- 预估标题与说明明确写着“修剪后预计文件大小”与“按素材码率与当前设置估算，实际以导出为准”。
- 估算考虑时长/速度、CRF 或码率、编码器与预设、分辨率/宽高比变化（含裁剪、缩放、旋转）、帧率、音频码率/采样率/声道。GIF 用宽高、帧率、时长和校准后的每像素每帧系数估算。

## 2. FFmpeg 引擎热更新

### 2.1 检查更新

- 预览版“检查更新”按钮成功访问 GyanD/codexffmpeg 的 GitHub Releases API。
- 返回最新：`2026-12-24-git-2e805fa820`，资产 `ffmpeg-2026-12-24-git-2e805fa820-essentials_build.zip`，124,596,601 字节。界面显示“发现新构建”，并启用了“下载并热更新”。

### 2.2 本地 ZIP 安装与热切换

- 测试 ZIP 80,799,888 字节，包含 `bin/ffmpeg.exe` 与 `bin/ffprobe.exe`。
- 通过 `POST /api/engine/install-local` 安装，4.1 秒完成；`changed: true`，`source: local`。
- 切换前后 `/api/health` 的 `uptime` 连续增加，服务器进程没有重启。
- 启用本地包后 `/api/selftest` 为 H.264+AAC 编码/ffprobe 解析通过（约 1.0 秒，130,359 字节）。
- 已安装版本列表显示内置与本地两个版本；点击“恢复内置版本”切回 gyan.dev 9.1，再“设为当前”切回本地包，均成功。
- 重启服务后读取 `data/engine/active.json`，仍然使用已选择的本地引擎，说明持久化生效。

### 2.3 在线下载并热更新

- 因测试网络的 GitHub Release 大文件下载被限速到约 23 KB/s，真实约 119 MB 更新包没有在合理时间内下载完；未把它算作完整的真实在线更新成功。
- 为覆盖完整路径，使用本地 mock GitHub Releases API（相同的响应结构、相同 80,799,888 字节 ZIP）测试“检查更新 → 下载 → 校验 → 自检 → 切换”：
  - `check-update` 返回可更新，`update-latest` 4.19 秒完成。
  - `source: upstream`，`upstreamTag: mock-2026-12-26-git-preview`，已安装版本变为 2 个。
  - 切换前后 `uptime` 8 → 12，同一进程；随后自检通过（约 1.0 秒）。
- 下载实现先请求 GitHub 的 release asset API（`Accept: application/octet-stream`），失败再尝试浏览器下载 URL；设置 30 秒响应超时、30 秒无数据空闲超时、10 分钟总时限与 600 MB 大小上限，失败时保留当前引擎。

### 2.4 失败与安全

- 上传 4.2 KB 的无效 ZIP（没有 ffmpeg.exe/ffprobe.exe）：返回 422 与“引擎 ZIP 中缺少 ffmpeg.exe 或 ffprobe.exe”，当前引擎和版本列表不变，`engine.busy` 已清零。
- 小于 1 MB 的包会被拒绝；`scripts/extract-engine.ps1` 只从 ZIP 中读取 `bin/ffmpeg.exe`、`bin/ffprobe.exe`（也接受根目录同名文件），输出路径固定为暂存目录，不使用压缩包里的路径，不会解压其他文件。
- 候选版本先运行 `-version`/编码器探测与 H.264+AAC 自检，成功后才写入 `active.json`；失败会清理暂存目录。

## 3. 浏览器界面

- 390×844 与 1280×800 下检查工作台、格式转换、剪辑工坊、媒体信息、任务队列、引擎与设置：
  - `document.documentElement.scrollWidth` 与 `innerWidth` 相等（390/1280）。
  - 每条路由的可见元素没有超出视口左右边界，六条均 `clippedCount = 0`。
- 修复了窄屏下系统页 `sys-binary` 路径卡片被长路径撑出屏幕的问题（`min-width: 0` / `minmax(0,1fr)` 约束）。
- 点击“检查更新”后，页面显示真实上游新构建与归档大小；更新 toast 与按钮状态正常。
- 引擎页在 390 px 下热更新说明、按钮、更新结果与版本列表纵向排列，无横向溢出。
- 新界面截图 `docs/preview-engine.png` 与更新后的 `docs/preview-edit.png` 取自同一套 1.2.0 页面；其余 1.1.0 截图保留（布局未改）。

## 4. 发布包

- `scripts/build-release.ps1` 在隔离预览目录生成 `FFmpegStudio-1.2.0-win64.zip` 与 `.sha256`。
- 干净目录解压后：
  - `scripts/smoke-test.ps1` PASS，`/api/health` 返回应用 1.2.0、FFmpeg 9.1；自检 234 ms / 130,359 字节。
  - 上传演示 MP4 后 `/api/preview` 返回 estimate `1414019` 字节（默认 MP4 CRF 20）。
  - 包内 `scripts/extract-engine.ps1` 完成本地 ZIP 安装：4.5 秒，`source: local`，同一进程；自检通过。
  - 重启包内服务后仍使用本地引擎，自检 235 ms。
  - 包内没有 `data/engine`、`data/server.json`、`data/uploads`、`data/jobs` 等运行数据。
- `portable/build-portable.ps1` 生成 `FFmpegStudio-Portable-1.2.0.exe`，资源版本 1.2.0.0、产品版本 1.2.0，互斥量 `FFmpegStudioPortable_1_2_0`，sha256 文件与 EXE 一致。
- 便携版说明：本轮构建并核对了 EXE 版本资源与 sha256，但没有在本机重复执行首次启动/二次复用。测试机上同时运行着共用 `%LOCALAPPDATA%\FFmpegStudio` 数据目录的 1.0.1 与 1.1.0 便携版，启动 1.2.0 会改写共享的 `server.json` 并可能干扰旧实例，所以没有强行启动。1.1.0 曾完成同一启动器的首次解压、二次复用与自检；1.2.0 启动器只改了版本号、互斥量和打包内容。首次使用 1.2.0 前建议先退出旧便携版。

## 5. 已知边界

- 输出大小是估算值，不编码就无法知道 CRF 的精确结果；素材内容、编码器版本和两遍编码都会影响实际大小。
- 在线热更新依赖 GitHub Releases API 与 release-assets 下载；网络受限时会超时，应改用本地 ZIP 导入。
- 热更新只替换 FFmpeg/ffprobe 可执行文件，不更新随包附带的 FFmpeg 源码/许可文件或 `BUILD_INFO.txt`；用于个人更新引擎，不等同于发行新版本。
- 硬件编码按钮状态只表示 FFmpeg 编译了对应接口，实际是否可用取决于显卡、驱动和会话。
- 默认任务并发为 1，可通过 `FFSTUDIO_CONCURRENCY` 调整到 1–3。
- 界面无多轨时间线、实时滤镜画面合成或字幕轨道编辑；当前仍以“源素材预览 + 导出后处理”为主。
- 便携版未做商业代码签名，SmartScreen 可能提示。

## 复现

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-release.ps1
powershell -ExecutionPolicy Bypass -File .\portable\build-portable.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\smoke-test.ps1
```

或直接：

```powershell
.\Start.bat
```

然后访问 `http://127.0.0.1:4318`。

## 说明

- 性能数字来自上述测试机，不代表所有设备。
- 测试输出和演示数据只放在临时目录，不进入源码仓库或发布资产。
