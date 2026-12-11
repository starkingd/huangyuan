# 荒原

一款像素风元素搜打撤游戏的可玩原型。带上刻印进入地图，探索物资点、挑战领主，在五分钟内撤离。回到后勤处后，整理刻印和功法，再决定下一局带什么。

**[看 25 秒实机](https://starkingd.github.io/huangyuan/#watch)** · **[浏览器试玩](https://wuxing-bianjing-67026365.pages.dev/)** · **[Windows 客户端](https://wuxing-client-67026365.pages.dev/ElementalExpanse-Client.exe)**

[![点击观看《荒原》实机短片](docs/media/swords.png)](https://starkingd.github.io/huangyuan/#watch)

《荒原》原名《五行边境》。已有试玩包仍显示旧名，仍可使用原来的入口与存档。

## 当前版本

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
- [`docs/`](docs/)：GitHub Pages 宣传页和实机截图。

## 许可

本仓库的项目原创内容按 [MIT](LICENSE) 发布。随附的 Noto Sans SC 字体子集按 [SIL Open Font License 1.1](game/fonts/OFL.txt) 分发。
