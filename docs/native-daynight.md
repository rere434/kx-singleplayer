# 原地图昼夜（M37）
## 原数据与界面证据
- [官网教程《开心中的日夜》](https://kx.99.com/guide/task/jiaocheng1.shtml) 明确游戏一昼夜两小时、日夜怪物有所不同。实际看过[百灵真人对白图](https://img8.99.com/kx/images/guide/task/normal/jiaocheng/jc1_02.jpg)和[夜间小骷髅图](https://img8.99.com/kx/images/guide/task/normal/jiaocheng/jc1_03.jpg)，前者证日夜说明，后者证物种/战场内容，不给出精确的色彩转换算法、日夜时长占比或气候调度。本机仅新增原地图即时昼夜表现。
- 本机5670样本 `ini/GameMap.dat` 共2630条ID记录，0号File=NULL不代表实际地图；2629可绑定物理地图域，2452个switch=1、177个switch=0。四个ARGB色和switch字段齐。竹林202、南门100/11330/11331、演武场10305/10429–10433/10529的原键全部一致（昼00FFFFFF、夕FFFFAAAA、夜FF9999FF、曦FFAAAAFF）。洞窟10089 switch=0，保留中性。例如原域11344（5boss-dec01）原夕FFFB9E70/夜FF7279A3/曦FFA0BDF7，且switch=0；运行时逐域读取，不把竹林默认色硬套全部地图。
- 地景同物理文件而多逻辑ID：存在经原传送/合法读档确定的真实到达域时，用该域精确记录；否则只在所有同物理文件候选域的色、switch、音源完全一致时允许共同显示。路标上临时选中的NPC域不是到达域；缺记录、字段冲突、地图预览/非原地图、关闭配置均保持中性。资源中原地图本身缺失不会凭空生成。
- 原ARGB的Alpha字段保留为证据，不直接当覆盖层；RGB乘色是本机明确解释。昼/夜以原精确RGB保持亮色/夜色；黄昏分段从昼→原夕色→夜；黎明从夜→原曦色→昼。地面DDSTGA实际贴图乘色，真实模型/场景/溜宠所在depth平面同步；HUD、坐标文字、路标、碰撞/路径、战斗地图不染色。雷达坐标后附2字当前时段（新增本机可读提示，不冒称复原原天气控件）。
- 原 GameMap.daysound/nightsound 通过 `ini/SoundRes.ini` 精确且唯一的键定位，攻击音多个备选记录不影响其余唯一映射。当前四图实际原 `sound/Event-dawn.wav`、`sound/Event-Night.wav` 都未随样本解出，所以不播放替代音效，原区域音乐继续。完整本机若文件实际存在且成功解码才在同地图进入对应昼/夜段时播放对应WAV一次；若原特定地图昼夜键实际映射OGG，且该OGG存在能解码，按当前段循环该原曲，临时暂停区域曲避免两个BGM叠加，缺/退出/切段时回到原区域逻辑。原切换时点/区域与昼夜音乐优先级未能反向证实，上述是可关闭的本机适配。
- 原教程说夜间百灵山需败5只小骷髅：样本原Map.dat ID2000百灵山→GameMap bailing.DMap，MapFlagNPC 4646(149,194)小骷髅，EudemonType 300510 外观437，原MonsterType多条ID均为该物种；**样本实际缺bailing.DMap、437原模型和该域服务器刷怪/NPC任务奖励明细**。不把其他同名怪、现有骨将军或任意地图当原夜怪；未实现该任务/夜间掉率/遭遇改变。日夜视觉不改变任何战斗结果、原捕捉限制或生活系统。
## 本机配置
源项目 `rules/native_daynight.json`；用户可在 Godot 用户数据目录（Windows 通常 %APPDATA%/Godot/app_userdata/KXOfflineRPG）保存 `native_daynight.local.json` 覆盖，不需要编辑器。切回资源台并再次进入真实地图后重新读取。实际字段：
- enabled: true/false；clock_mode: wall（默认按本机Unix时间连续推进，离线/暂停/战斗/菜单也经过时间）/session（进程单调时钟，重新开游戏从进程开始，不靠存档）/fixed（固定相位供本机玩家、截图和调试，不影响战斗奖励）。
- day_seconds=3000, nightfall_seconds=600, night_seconds=3000, dawn_seconds=600；总7200秒即官网2小时，每段1–86400秒可改，比例是独立本机设定并非已知原比例。clock_offset_seconds 默认0，用于调整相位；fixed_phase允许day/nightfall/night/dawn，fixed_progress默认0.5，固定黄昏/黎明中点取到原色。
- tint_strength=1.0（0到1）；sound_enabled、sound_gain_db（-60至0）、phase_bgm_enabled（true默认，亦尊重已关闭的区域音乐）。未识别字段、坏数值/模式、非法符号链接拒绝并保持中性，不默默回落。所有调整不写入人物、物品、地图存档；视觉时钟独立于奖励所用日历。
## 复验
`GODOT=/path/to/Godot_4.6 tests/native_daynight_host.sh --asset-root=本机解包根 --supplement-root=竹林补充根`。实际全源域、四原色和物理地图例外、战斗/回图、10秒试验时钟、原音确实缺失，附隔离合成冲突域与安全WAV解码契约。合成WAV只是测试夹具，非原客户端音效。
