# 荒原

[![荒原：白玉面具剑客与纸雕群山](docs/media/share.jpg)](https://starkingd.github.io/huangyuan/)

**[开始试玩](https://starkingd.github.io/huangyuan/play/) · [游戏主页](https://starkingd.github.io/huangyuan/) · [24 秒实机预告](https://starkingd.github.io/huangyuan/#trailer)**

《荒原》是一款用 Godot 制作的纸雕风搜打撤游戏。你有五分钟，背包能放三枚刻印。新捡到的刻印当场就能用，想带回仓库，得先活着走出撤离门。

## 落下的剑别浪费

[![天女散花落剑，再用万剑归宗把散落的剑召成剑龙](docs/media/preview.gif)](https://starkingd.github.io/huangyuan/#watch)

「天女散花」的剑会在地上留十五秒。接着用「万剑归宗」，就能把它们收回来，聚成一条跟着你指向飞的剑龙。收剑只花 1 点法力，凭空造剑要花 3 点。每柄剑只要打中一次就碎。

换一套刻印，打法也会变。可以唤醒一片树林，指挥树精围攻领主；也可以先筑墙挡路，再让虚空球吞掉那堵墙，扩大吸引范围。[看三段战斗实录](https://starkingd.github.io/huangyuan/#watch)

## 玩第一局

[网页版](https://starkingd.github.io/huangyuan/play/)直接进入后勤处，单人游玩，不用登录。进度留在当前设备的浏览器里，不跨设备同步。清除网站数据会删除存档。

- 电脑：右键移动，按 `A` 后左键普攻，`Q W E R` 施法，`F` 开箱或撤离，`Tab` 查看背包。
- 手机：横屏游玩，左手滑动控制移动，右手拖动技能选择方向。
- 首次出发可以直接用火矢、岩墙和潮纹。实录里的九转刻印需要合成。没找到配方也能试，成功后会自动记入配方簿。

## 从源码运行

用 **Godot 4.5.1** 导入 [game/project.godot](game/project.godot)，等资源导入完按 `F5`。在编辑器里可以免账号试玩。想试高阶组合，可以在选角时选「万象行者」。这个角色不包含在网页个人档里。

也可以从仓库根目录运行：

```sh
godot --headless --path game --import
godot --path game res://role_select.tscn
```

回归测试：

```sh
godot --headless --path game --script res://tests/smoke.gd
godot --headless --path game --script res://tests/dragon_balance.gd
godot --headless --path game --script res://tests/overhead_commands.gd
godot --headless --path game --script res://tests/ink_music.gd
```

[game/](game/) 是游戏工程，包含[纸雕场景](game/paper/)、[模型生成工具](game/tools/paper/)、[配乐](game/music/ink/)和[玩法测试](game/tests/)。模型已经随项目提供，运行游戏不需要安装 Node.js。

[docs/](docs/) 是官网和网页试玩包。[构建与发布说明](docs/README.md)列出了重新导出的方法。可选的[联机服务](game/packaging/coop/)不参与官网单人试玩；自行部署时请使用自己的服务名和地址。

## 许可

项目代码采用 [MIT](LICENSE)。[纸雕动画数据](game/paper/NOTICE.txt)、[游戏字体](game/fonts/OFL.txt)、[网页题字](docs/media/ma-shan-zheng-OFL.txt)、[图标](docs/media/lucide-LICENSE.txt)和 [Godot 引擎及其依赖](docs/play/NOTICES.txt)保留各自的许可与署名。
