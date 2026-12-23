# 离线技能演出

不从互联网读取素材。原始 C3 模型、DDS、WAV、OGG、派生 WebP、完整技能表均不属于本源码仓库。运行时从用户选择的合法本地客户端目录和本机缓存读取。只解析明文数据，不执行客户端或附件程序。

## 生成外部特效缓存

Python 3.10+，安装 **numpy、Pillow**。预处理与运行是两回事：生成缓存后，游戏运行不需要 Python 或 C++。

```text
py -m pip install numpy Pillow
py tools/fx_prepare.py --root "D:\KXClient" --cache "D:\KXCache\fx"
```

如果有先前的技能演示资源包，将其中的目录作为第二来源，而不是当作新客户端本来就有的文件：

```text
py tools/fx_prepare.py --root "D:\KXClient" --extra-fx "D:\开心OL_DEMO资源包\04_技能特效" --cache "D:\KXCache\fx"
```

只做两招可加 `--skills 760023 600006`。默认按明文 `ini/sdb_tsv/MagicType.tsv` 索引所有等级，烘焙实际出现而且本地有源目录的效果，根目录优先。输入文件变化后重跑。缓存文件夹**不要放在仓库或客户端内**。设置当前进程环境 `KX_FX_CACHE` 为这份缓存的绝对路径，或者将内容放入 Godot 的 `user://kx_fx`。Windows 默认 NumPy 渲染，无需编译器；Linux/macOS 若有 c++，会在临时目录仅编译随仓库的 raster.cpp 提速，可用 `--portable` 强制纯 NumPy。成功时标准输出返回表行数及可播放组数。详细缺口见外部 effects.json 的 groups、missingAudio、sourceErrors。

### 实际读取什么

- MagicType 的 idType:uLevel 对应 intone / attack / hit / back 各阶段。保留施法者、目标、地面、屏幕锚点；表中的动作号使用 `action_cue` 发出，不把它当作角色动画已经绑定。伤害、控制不由 FX 决定。
- 外部 C3 网格、UV、关键帧、逐帧粒子记录与 DDS → 离线透明帧图集 → Godot Node2D 逐帧绘制；不是把模糊的技能标签贴到自绘圆环上。原 DDS 同目录同名优先；同编号推定绑定单列 `inferMaterialLayers`。未解析的数据、无贴图、组重名都记录，不凭空替代。
- 画面仍是二维投影，不是原引擎逐像素复刻。摄像机、混合光照、粒子尺寸、30 fps 基准、UV 格位、屏幕缩放有近似；不实现原版 CAME、SHAP 拖尾、飞行物索引。循环/弹道不靠虚构效果掩盖。
- 阶段器使用 `uTimeDelayBeforeStart/uIntoneDelay/uAtkDelay/uHitCount/uHitInterval`，不假设 0 毫秒就等于原版角色动画瞬发。需要把动作结束点与伤害帧锁定时，由宿主调用 `play_phase`，不要同时调用 `play_skill`。
- 音效按表相对路径（斜线/大小写归一）读取原 WAV/OGG；无文件就回报。BGM 支持指定本地 OGG、循环、静音；不擅自挑另一首充当同款。此功能不会改战斗结算。

## Godot 4.6 接口

```gdscript
var fx := preload("res://fx/skill_fx.gd").new()
add_child(fx)
if fx.setup(external_client_root, external_fx_cache):
    fx.play_skill(760023, Vector2(220,235), Vector2(485,235)) # 此节点本地坐标
    fx.audio.music("music/BGM-Battle-grassland.ogg")
```

`describe(id, level=1)` 提供来源路由和动作字段；`play_phase(id,"hit",caster,target,level=1)` 单放动作。 `asset_missing(id,field,name,reason)` 区分缺文件、未烘焙、缺材质等。声音独立可用：实例化 `res://audio/external_audio.gd`，`setup(client_root)` 后 `play("sound/Choice.wav")` 或 `music("music/BGM-Area-grassland01.ogg")`；`music("")` 停止 BGM。

## 本次输入验证（不等于原客户端验收）

两来源组合：1334 个技能 ID / 3668 条技能等级行；表引用 658 个唯一效果名，29 个能出彩色帧，其中 7 个来自新远程包，22 个来自早期提供的补充包。另 628 名缺源目录、1 个御剑命中组有几何但没可用贴图；29 个能出图的组里，24 组没有记录缺层，另 5 组只恢复部分：action_beckon、cuttr_goddis、cuttr_godtr、eudattackice、magic_100008_role。能绘制不代表与原版逐像素一致。这是技能表自身的统计；后续按普通攻击动作查到的附加组另计，当前四种竹境物种没有可实际绘出的原普攻组。整包预处理 579 个可渲染网格/粒子层，按原路径共索引 56 个声音文件；表中另有 40 个不同的音频引用在此目录未提供。不能把这 29 组误作 29 个完整技能，或把 1334 条目当成均可显示的完整演出。

- **760023**：真起手 100knife1_conjure（5 网格+4 粒子层）；真命中 100knife1_atk（6+10）；真音效 Skill-ltzr.wav。
- **600006**：同一原起手；独立命中 twilightdance_hit（6+5）；表内同一 WAV。
- **760027**：bloodknife（5+9）与 Skill-xixue.wav，亦可单独用 `--portable --skills 760027` 成功烘焙。
- **100003 御剑术**：额外包提供起手，但缺可核对贴图的命中只记录缺失；当前远程包也没有表引的 Skill-yjs.wav，不使用替身。
- **6100003 彗星乱舞**：表动作和音画定义为不同栏；没有特效名就不画虚构特效。

实测命令（替换可执行文件和路径）：

```text
godot --headless --path . --script res://tests/fx/smoke.gd -- "D:\KXClient" "D:\KXCache\fx"
```

Linux Godot 4.6.stable.official.89cea1439：760023 / 600006 合计启动 4 个图层，首次帧与峰值帧确实有像素变化；原音频进入音频总线，混音缓冲有非零样本；Ogg 背景音乐开始播放。无头使用 Dummy 声卡，不是 Windows 扬声器听感验证。带窗口并在命令末附保存 PNG 路径，可抓实际引擎帧。

普通战斗的[剑气千秋双目标连击](../docs/skill-100008-impact.md)已按受伤事件接回两只敌人，并区分缺素材与缺整组。

三项既有队伍技能的原表动作、多人锚点和实际缺件见 [原队伍技能演出](../docs/source-party-casts.md)。
