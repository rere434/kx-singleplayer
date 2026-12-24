# Windows：先准备本机目录，再开始游戏

**手上已有原资源：**把离线试玩包完整解压，先关闭游戏。在试玩包目录打开命令提示符，运行：

```bat
Prepare-Local.cmd "D:\KX\已展开的客户端"
```

给的是能直接看到 `map`、`ani`、`c3`、`data`、`ini` 文件夹的那一层，不是压缩包、原客户端 EXE，也不是安装盘盘符。也可以双击 `Prepare-Local.cmd` 选择主目录。这里只读已展开的明文资源，不运行原客户端，不连接原服，不填补缺失数据。

**可选补充根：**如果还有之前的竹林和特效样本，把共同父目录作为第二个参数，无须挨个选文件或复制图片。

```bat
Prepare-Local.cmd "D:\KXClient" "D:\KX补充样本"
```

可识别的补充形式：第二份同结构客户端；共用一层的 `开心OL_DEMO资源包\02_地图_bamboo` 与 `04_技能特效\c3\effect`；或解压到 `part2\开心OL_DEMO资源包\02_地图_bamboo`、`part5\开心OL_DEMO资源包\04_技能特效`。只给单独的竹林目录、技能目录也可以。主根优先，补充来源分开记录。

### 运行结果怎么看

- 工具默认先索引，再依据本地 `ini\sdb_tsv\MagicType.tsv` 逐组生成实际可找到的原特效图集。首次读全量目录可能较久；每生成一组都会打印状态。表里有名字但原文件缺失会明确记录，不能把“已准备”读作“所有技能完整还原”。
- 末行 JSON 是结果。`ok:true` 且 `mode:"prepared"` 表示成功；`mode:"reused_verified"` 表示既有缓存已核对 SHA256，不必重烘。看 `coverage.ready/requestedGroups` 知道多少组确实有图集，`group_status` 可区分处理不完整、缺组和无可渲染材质。`--force-index` 会强制重查原文件（例如外部工具曾保留旧大小、修改时间）。
- 准备完成后开 `KXOffline.exe`（同目录应有配套 PCK）；从源码启动可用 `Start-Windows.cmd`。游戏会记住主根、地图补充根和缓存目录。不修改玩家存档，也不改原资源。
- 默认输出都是本机文件：`%APPDATA%\KXOfflineRPG\kx_catalog`（盘点及缺失引用）、`kx_fx\effects.json` 与 `atlases`（可播放特效）、`prepare.local.json`（准备结果）、`connection.json`（路径）。本机报告含个人磁盘路径，不建议上传；原素材、图集与截图不进代码仓。
- 如两次同时运行，工具拒绝同时发布到同一缓存。仅在确认没有进程仍在准备且上次已异常退出时，才手动检查该缓存中的 `.prepare.lock`。图集和新索引分别校验；未完成的生成不会取代已有 `effects.json`。老版本缓存不会主动清理。

### Python 是预处理依赖，不是游戏依赖

Windows 新生成特效缓存需 **Python 3.10+、NumPy、Pillow**，不用编译器。脚本不自行安装软件，也不偷偷联网。如果仅缺这两个库，且你希望安装，可自己运行：

```bat
py -3 -m pip install numpy Pillow
```

离线电脑也可使用事先取得、匹配本机 Python/系统的本地 wheel 文件；脚本不会替你下载。若没有 Python，直接开 EXE 仍能选择本机资源根，进入游戏；地图、单位和本地音频等按已有素材与程序支持加载。**从零生成同样的特效缓存目前没有纯 Godot/免 Python 的途径。**如果另一台电脑已从同一版本资源生成完整缓存，可将 `effects.json` 和对应的整个 `atlases` 文件夹一并放入 `%APPDATA%\KXOfflineRPG\kx_fx`，游戏读取它们不需要 Python；声音仍要对应的本机资源根。也可用当前会话的 `KX_FX_CACHE` 指定该缓存，不替代客户端资源根。

### 常用变体

仅盘点（不写游戏选择、不烘焙；仅需 Python 标准库）：

```bat
Prepare-Local.cmd --root "D:\KXClient" --check-only
```

缓存放另一块盘（独立目录，不要放进客户端/项目）；两种方式任选：

```bat
Prepare-Local.cmd "D:\KXClient" --fx-cache "E:\KXLocal\FX"
set "KX_FX_CACHE=E:\KXLocal\FX"
```

同时导入可选本机幻兽宝典：`--codex` 可传 XLSX、CSV 合集 ZIP 或相应目录；不传就不动已有宝典。两种都给可重复此参数；需要单独导入时参阅对应 importer，和战斗公式、服务器掉落是不同数据。路径错误会明确报错，不以空表替换现有宝典。

```bat
Prepare-Local.cmd "D:\KXClient" "D:\KX补充样本" --codex "D:\我的资料\开心幻兽宝典.xlsx"
```

只烘两招做诊断（不要用生产缓存；`--data-dir` 为本次诊断隔离路径，游戏不会默认读取这个隔离目录）：

```bat
Prepare-Local.cmd --root "D:\KXClient" --data-dir "E:\KX测试\Profile" --fx-cache "E:\KX测试\试招" --skills 760023 600006
```

退出码：`0` 成功或通过只读盘点；`2` 参数/输入/缓存准备失败；`3` Python 或生成特效的库缺失。没有原资源时不必运行脚本，游戏的原创练习场与部分功能仍可用；它们不是原版地图或完整原特效。

### 本轮验证边界

在 Linux 以与 Windows 相同的纯 NumPy 光栅路径验证：不存在目录/空目录返回 2；空目录不修改连接设置。四图原样本（客户端资料版本 5670）索引 15,565 个文件；两招 760023、600006 对应 3 个可用组（共用起手），实际生成 3 个图集，Godot 4.6 的战斗演出调用启动 4 层并各播放一次原 WAV，两招起手与高亮帧像素不同。无头音频采到非零样本，不是 Windows 真机听感验收。Windows CMD 外壳和磁盘选择框本轮未在 Win11 桌面点验。

相同素材第二次运行实测返回 `reused_verified`。同条命令再给真实 CSV 合集，导入 124 只幻兽并复用已核对的特效缓存。随后给不存在的 XLSX，退出码 2，原 `kx_codex/catalog.json` 的 SHA256 保持不变。这只验证本地数据、路径选择及缓存，不证明宝典字段已接入具体战斗判定。


### 已有明文配置与原目录并存

选同时包含原地图、模型及配置目录的**资源根**，不用把文件拖进工程，也不要手动覆盖原客户端。若已有同版本 `ini_明文/`，Prepare 按相对路径优先选其中的普通文件；仅当该项缺失时才找 `ini/` 对应文件。比如明文 `ini_明文/sdb_tsv/MagicType.tsv` 与原 `ini/Action3DEffect.ini` 可同时使用。已选文件损坏、同名大小写冲突、链接或重解析点会报告，不静默换另一份。程序不生成明文、不转换不透明 DAT，只读取已有部分。地图和原美术仍由各自原目录提供。

先运行 `Prepare-Local.cmd --doctor "D:\游戏\资源根"`（或 `python tools/preflight_local.py --root "D:\游戏\资源根" --json`）查看 `source_checks.table_files` 的实际来源。正常准备仍用 `Prepare-Local.cmd "D:\游戏\资源根"`；索引保留两边的物理文件，实际特效配方来源记在本机准备报告 `fx_recipe_files`。同字节大小和同修改时间的配方更改也会重建缓存；原目录和存档均不被 Prepare 修改。

**同一目录中的战斗与幻兽读表。** 保留本机 ini/ 和同级 ini_明文/ 即可。除了创角、任务与中央资料库，实际战斗快捷键、御剑原镜头的 CameraTrack.ini / MagicType.tsv、元婴神力/试劫原 DAT、内丹和幻兽六维、捕兽窗口的物种→头像，也按每个逻辑文件优先读现有明文，再回原位置。不是整目录二选一，不需解密或编辑原档。文件被目录占位、大小写冲突或链接均关闭该来源，不静默躲回原档。C3、DDS、ANI、EC及外部缓存仍按其原目录读取。

建筑原资料可不运行游戏直接查：`Prepare-Local.cmd --scene-parts "D:\KXClient" --scene cb-house08-01.scene --with-cells --verify-masks`。批量盘点、位图核对和独立私有预览见 [原场景部件/建筑](local-scene-buildings.md)。
