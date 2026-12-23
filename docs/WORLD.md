# 地图：原资源接入范围

地图素材不随代码/公开仓库分发；不需要把客户端文件拷入工程。将资源位置指到含 `map/map`、`map/puzzle`、`ani`、`data/map` 的**已展开**目录。运行时只读，不执行附件或客户端程序。另一个原资源根可通过 `world.set_supplement_root(path)` 提供；先读主根，缺失时才读补充。旧独立竹林样本可选择含 `bamboo.dmap`、`tiles/bg/dds` 的 `02_地图_bamboo` 目录，只允许地图、层名和 DDS 编号同时匹配。未配置或未发现 DMAP 时进入**原创练习庭**，不是原作地图。内置图像资产数为零。

## 运行链

1. 枚举根目录 `map/map/*.dmap`。可动态发现地图 ID，并非限定四张。当前读取有界 DMAP 1005：宽高，按行 6 字节格 + 4 字节行尾，和主 PUL、附加 PUL 与静态 type-4 景物引用。不识别的版本报错，不拿小地图放大顶替。
2. 解析每张 PUL 内 ANI 路径、矩形图块阵和空标记 65535。按 `[PuzzleN]/Frame0` 绑定原 DDS；动态帧在本轮仅取 Frame0。不以文件名猜图。额外背景先于主层；异尺寸背景目前居中估算，不宣称复现原版视差。缺失图不替画、不做网络请求，显示覆盖率。四图来自样本目录，其他地图可能需要支持另外的数据版本/层类型。
3. 按需要加载屏内图块，按基础层→角色/静态摆件（脚下 Y 排序）显示；角色来自项目真实 3D Avatar，资产不可用时用地标明确替代。M 单独显示小地图，不参与底图合成；G 叠加可达格。
4. 格网判据为 `mask==0 && surface!=10`，仅取接近中心出生格的四邻连通区，8 邻寻路禁止穿墙角；WASD/方向键单步或点击走到目标。E 或点击绿菱形会先走到试炼入口，抵达才切战斗；该入口和出生点是单机演示设置，不是原服刷怪或地图传送点。返回地图不会立即重入。
5. 竹林沿用校准矩阵 `(750 + 28x - 28y, -215 + 14x + 14y)` 与原图水岸近似对齐；其他图按 64×32 菱形、网格与画面居中推算投影。未知视差、地图专用偏移、未识别的动画件/特效、遮挡及原客户端逐像素对齐仍需对照。静态挂件位移按 DMAP 记录中的位置和偏移读取，不把整段对象记录都计作已复现。

## 当前小样实测（Godot 4.6 Standard 本地可读文件）

| DMAP | 主要图块引用：可读/应有 | 附加背景引用：可读/应有 | 已识别静态摆件贴图：可读/引用 | 出生可达格 |
|---|---:|---:|---:|---:|
| bamboo | 60/60 | 0/60；选旧竹林原 DDS 补充后 60/60 | 0/0 | 585 |
| southgate | 117/117 | 0/90 | 5/5 | 355 |
| hou-pk01 | 264/264 | 0/192 | 23/23 | 1241 |
| 5topure05-01 | 240/240 | 无额外 PUL 引用 | 48/58（其余对象类型未全解析） | 2475 |

图块计数是**位置引用**，不是独立 DDS 数。透明空槽不算丢失；覆盖率仅代表对应路径文件存在，不等同其像素、全图摆件或显示完全等同原作。竹林两层合计 1536×640、原 44×44 格，589 个满足地表判据，其中 585 个与(22,22)连通；四图均通过寻路→战斗→返回不重复触发测试。Linux/Win11 图形和真机效果应分别验收。

## 接口与测试

`res://world/kx_world.gd` extends Control。先实例化并加入树，然后可设补充根，调用 `setup(root_path, "bamboo")`、`list_maps()`、`switch_map(id)`。信号 `map_changed(id)`、`encounter_requested()`、`notice(text)`。结算回图调用 `resume_world()`。调试用 `state()` 含本地绝对路径，不应上传；存档用 `save_state()` / `restore_state(data)`，只保存地图 ID、格位、主控和缩放。

Godot CLI：`godot --headless --path . --script res://tests/world_source.gd -- "C:/你的外部根" "C:/可选原竹林补充目录"`。有图形会话时另用 `godot --path . --script res://tests/world_render.gd -- "C:/你的外部根" "-" "C:/已创建的私有截图目录"`；不要把生成的地图画面提交到公开仓。

## 四图动态景物和环境声：当前源材料缺口（2026-12-24）

逐图核对普通 DMAP1005 对象段、原 PUL 实际使用的 ANI 帧记录、原文件及现有补充根。未发现可无推断增加的动态原画面或新环境声，因此本轮保留现状、不造粒子或水动画。下表不是全场景已完成的声明。

| 地图 | 原景物/图层数据 | 环境声与资源现状 |
|---|---|---|
| 竹林 bamboo | 主、背景各60块；实际帧索引全单帧；无 type-4 cover。独立附层移动字段70/70但原镜头关系仍未知。 | DMAP的直接环境音源 fallingwater01-loop.wav 缺；逻辑图202无 MusicRegion 区域。 |
| 南门 southgate | 主、背景实际使用的 ANI 行及5条 cover 均单帧。 | 逻辑100的原曲 BGM-Title-southgate.ogg 缺，同名 Area 曲不能替代；11330/11331 未见原乐区。 |
| 演武场 hou-pk01 | 主层和23 cover 单帧；额外 hou-pk01-bg01.pul 的192个非空格明确指 cartoonwater.ani 的 Puzzle0（FrameAmount=45，A_Water00..44.dds）。0/45源图，包含Frame0也没有；无已证帧间隔，不能借其他水花替代。 | 7个原逻辑域曲目一致，BGM-Battle-Boss.ogg 实有且现已实际播出。 |
| 无双古洞 5topure05-01 | 主层及58 cover 的实际 ANI 帧数均1；对象段其余151条 type-19 有31个实名景物效果（如 mine_040、QinM_firefly），与一个type-15声源共210条，结构核到末尾。当前原根及补充未找到这些实名的可用效果组，亦无能证明其对应的可读 INI/ANI 映射。 | DMAP multicoloredcrystal-loop.wav 缺；逻辑10089原曲 BGM-Area-grassland02.ogg 缺，只提供01，不能替曲。 |

四张地图涉及的12个逻辑域的 GameMap.dat 都列 daysound=Event-dawn、nightsound=Event-Night；SoundRes.ini 能明确关联 Event-dawn.wav、Event-Night.wav，但这两 WAV 均不在本样本。未证原昼夜时钟及触发规则，不播其他环境音。DMAP type-19（明确名、100字节记录）按同类开源 [DmapFile.cs](https://raw.githubusercontent.com/SantasCode/Tiled2Dmap/master/Dmap/DmapFile.cs) 和 [MapObjectType.cs](https://raw.githubusercontent.com/SantasCode/Tiled2Dmap/master/Dmap/MapObjectType.cs) 比较解释为新类景物效果记录；这些并非开心OL原客户端的完整渲染实现，未恢复其坐标/缩放时钟等字段。

独立 Godot4.6 实跑既有 `tests/field_music.gd`：14/14通过、352条可解析原乐区，演武场原OGG混音缓冲采得4096个采样帧，观测峰值约0.0290，切图即停止并释放；竹林、缺曲图保持静音。此为真实本机音源及混音，非Windows扬声器听感。补件后应以原实名路径、帧索引、原播放节奏和同图参照再验证，不把名字或单张静态涂层算成动态已恢复。
