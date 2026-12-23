# 直接玩：建角或回到上次原格

下载完整源码，准备本机原资源与 Godot 4.6 Standard。在 Windows 双击 **Play-Windows.cmd**；要指定档位可运行 `Play-Windows.cmd -Slot 2`。首次选择自己已经展开、可直接看到 `map`、`ani`、`c3`、`ini` 的客户端目录。不重新安装引擎，不登录，也不下载游戏资源。按需先用 `Prepare-Local.cmd` 烘焙特效。

* **空档**直接到现有正式建角页。要确认后才建角色；返回资源台不会占档。若缺出生地图，不会拿猜的地图或练习场代替。
* **已有正式角色**从该档的原图和格点续玩。素材换盘、档位损坏、落点不再可用会停在资源台，不搬人物或改存档。旧示范队没有门派，也不无声改成正式角色。
* **想先查图鉴、诊断或演武**，仍可运行原来的 `Start-Windows.cmd`。进了游戏也可以返回资源台，不会马上被扔回地图。
* 直接使用 Godot 的等效入口：`godot --path . -- --play --save-slot=2`。测试用隔离临时目录：`GODOT=/path/to/godot sh tests/quick_play.sh --chooser-source=/path/to/client`。

这是单机启动的便利功能，不是仿制登录器。建角仍使用[官网创建流程](https://kx.99.com/guide/intro/create.shtml)及[人物信息原图](https://img8.99.com/kx/images/guide/intro/create/4_2.jpg)作参考，回到的是当前玩家的真实场景。
