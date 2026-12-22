# 荒原

一款像素风元素搜打撤游戏的可玩原型。带上刻印进入地图，探索物资点、挑战领主，在五分钟内撤离。回到后勤处后，整理刻印和功法，再决定下一局带什么。

**内部开发分支：`toy-cloud`** · [公开官网](https://starkingd.github.io/huangyuan-site/) · [独立展示仓库](https://github.com/starkingd/huangyuan-site)

这里维护游戏源码。原发行版保留在 `main`，旧网址只通过 `site-redirect` 分支跳转。网站更新仅在独立展示仓库进行，不从此分支发布 Pages。

《荒原》原名《五行边境》。已有试玩包仍显示旧名，仍可使用原来的入口与存档。

## 哔哩哔哩 Toy

使用 `Huangyuan Toy` 导出预设，单人直接进入后勤处，仅个人档，不打包全解锁模板。云存档由 Toy SDK 提供，不需要自建服务。与原版客户端和 PWA 的存档隔离。

安装 Godot 4.5.1 和对应的 Web 导出模板，在仓库根目录用 PowerShell 执行：

```powershell
cd game
godot --headless --path . --import
./packaging/build_toy.ps1 -Godot (Get-Command godot).Source
node --test tests/toy_save.cjs
node tests/toy.cjs
```

浏览器测试需要 Node.js、Playwright 及 Chromium，可通过 `ELEMENTAL_BROWSER` 指定现有 Chrome 的路径。测试在本机临时端口上运行，模拟 SDK、换设备、换账号和断线。真实账号存取、客户端加载和发布权限仍须通过 B 站预览确认。

部署时只上传生成的 `game/build/Huangyuan-Toy.zip`，不得上传源码仓库、用户目录或开发密钥。相同作品更新沿用原 Toy，避免分裂玩家存档。

## 原版客户端

- 单人探索与组队联机，地图、资源点、怪物和领主随所选地图变化。
- 十二种元素、一至九转刻印，支持合成、分解、出战配置和功法系统。
- 「初行者」「远行者」是普通角色；「万象行者」从全解锁刻印开始，适合直接试招。
- 浏览器支持键鼠和手机触屏。存档留在当前设备，不跨设备同步。

## 从源码运行

1. 克隆或下载仓库，用 **Godot 4.5.1** 导入 [`game/project.godot`](game/project.godot)。
2. 等待资源导入，按 **F5** 启动。编辑器内可以直接试玩单人模式，无需账号。
3. 键鼠：右键移动，Q/W/E/R 施法，F 交互，Tab 打开状态与背包。手机用左侧摇杆与右侧技能按钮。

验证本地游戏（用本机 Godot 可执行文件替换 `godot`）：

```sh
cd game
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/smoke.gd
node --test "tests/coop_*.mjs"
```

使用支持 JSON import attributes 的 Node.js 运行联机测试。源码仓库不包含官方 Windows 更新器的签名私钥或用户数据。联机服务实现位于 [`game/packaging/coop/`](game/packaging/coop/)；自行部署时请使用自己的 Worker 服务名，并将客户端连接地址改到自己的实例。

## 目录

- [`game/`](game/)：完整 Godot 工程、资源、联机服务和测试。
- [`docs/`](docs/)：原发行版保留的历史素材，不是当前官网发布源。

## 许可

历史公开版本的 [MIT 许可证](LICENSE) 保留。随附的 Noto Sans SC 字体子集按 [SIL Open Font License 1.1](game/fonts/OFL.txt) 分发。
