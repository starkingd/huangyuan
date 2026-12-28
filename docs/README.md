# 荒原官网

[主页](https://starkingd.github.io/huangyuan/) · [单人试玩](https://starkingd.github.io/huangyuan/play/) · [游戏工程](../game/)

GitHub Pages 从 `main` 的 `/docs` 发布。首页是静态 HTML、CSS 和 JavaScript，`media/` 放实录、题图与声音，`play/` 是浏览器可直接加载的 Godot 导出包。

## 本地预览

从仓库根目录执行 `python -m http.server 8080 --bind 127.0.0.1 --directory docs`，打开 [本地主页](http://127.0.0.1:8080/)。试玩需要 HTTPS 或本机 HTTP，不能用文件协议启动。

## 更新游戏

安装 Godot 4.5.1、对应的 Web 导出模板和 PowerShell。从仓库根目录执行：

```powershell
$godot = (Get-Command godot).Source
& $godot --headless --path game --import
./game/packaging/build_site.ps1 -Godot $godot
```

脚本复用单人预设，只将游戏运行所需的文件写到 `docs/play/`。网页入口显式选择本机存档，不连接平台 SDK。更新引擎版本时同步更新 [引擎及依赖声明](play/NOTICES.txt)。不要手改导出的引擎脚本或二进制文件。

## 平台适配

[单人导出脚本](../game/packaging/build_toy.ps1)另行生成 `game/build/Huangyuan-Toy.zip`，用于支持 Toy SDK 的环境。它与 GitHub 试玩入口分开，真实平台权限和存档须在平台上验证。

浏览器测试需要 Node.js、Playwright 和 Chromium，可用环境变量 `ELEMENTAL_BROWSER` 指定浏览器路径：

```sh
node --test game/tests/toy_save.cjs
node game/tests/toy.cjs
```

[返回项目说明](../README.md)
