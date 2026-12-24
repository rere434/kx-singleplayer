# 本机地图原环境声

普通探索按已展开的 DMAP 1005 读取有界对象列表。仅支持已核固定布局的 type4/15/19，可识别 type15 中直接写出的 `sound/*-loop.wav`。可选的井水或古洞声不是地图BGM、战斗特效声或全机系统音。若整段有不支持的记录/不安全路径、图内有多个候选、文件缺失、软链或坏WAV，保持静默；没有就不找同名近似音。资源只留在玩家本机，地图/人物存档不写入声音状态。

|当前私有样本|原对象|当前结果|
|---|---|---|
|竹林 bamboo|1个type15，`sound/fallingwater01-loop.wav`，源数据(1814,787;1500,90)|无精确原WAV，静默|
|古洞 5topure05-01|1个type15，`sound/multicoloredcrystal-loop.wav`，源数据(3817,703;1000,90)|无精确原WAV，静默|
|southgate / hou-pk01|各自有5/23个type4，无type15|不播放其他图的声音|

古洞对象列亦可顺序读出58处type4和151处type19（效果摆放）；这里仅跳过已核长度，不代表把这些效果显示出来。目录中的其他素材即便名字相似，也不作地图声音原外键。只接入有效的本机单声道/双声道、8/16位普通PCM WAV，整段不大于16MiB，混音后可随真实地图切换、隐藏或离开而停/恢复。它当前是**单机等响度房间循环**，未证实源(坐标、范围、音量)到本机像素/响度公式，不模拟原作空间衰减或远近。默认-24dB，可在 `user://map_ambient.local.json` 写 `{"enabled":true,"local_gain_db":-30}`，范围-80..0dB。无效参数不暗中补默认；设false完全关闭。仓库不包含音效文件。

依据：[官网原游戏界面介绍](https://kx.99.com/guide/intro/character_info.shtml)说明系统设置包含音量；这不是地图空间音效参数的证据。本功能没有新增或模仿设置窗口。CLI：`godot --headless --path . -s res://tools/map_ambient_probe.gd -- --source=D:/实际目录 --maps=bamboo,5topure05-01`。可另加`--supplement=...`。测试`python tests/map_ambient_test.py --godot godot --source D:/实际目录`用自制地图和仅含零采样的静音WAV验证开启/隐藏/显示、切图、错误与缺档；不称作原声听感或Win11音频验收。
