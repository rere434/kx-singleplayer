# 原动作声音外键：SoundRes / ActionSound

本次只读取用户本机已经解包的原音效，不获取外部声音或音乐、不合成替代声音、不把音频或缓存放进 Git。

## 已核事实与原缺口

- 5670 `ActionSound.ini` 有 7,580 唯一精确动作键，旧无后缀解析只认 7,493 键／878 stem；另 87 键／37 项实际显式 .wav 值，目标树列 86 键／36 个文件，云样本没有这些文件。
- `SoundRes.ini` 有 957 个不同节，100 个真实动作声组含多个声明。864 个动作 stem 有合法明确原组；目标树这 864 组声明的文件都列出（文件树不等于本机可播）。旧拼 `stem.wav/.ogg` 会漏掉 80 组／1,895 键（包括真实别名和只带后缀的变体）；一项无组但同stem唯一文件保持原精确兼容，13项未核。原组中的6个合法动物 OGG stem 本期只记录来源，尚未做该格式真播放；不拿 OGG 或音乐替代 WAV。
- 当前授权云样本的 sound 层50 WAV，48有完整原 PCM 数据及一致 RIFF 长度，两个36B坏文件 FlowingWater-loop.wav 和 Water-loop.wav 拒绝，不用下划线相近文件代替。18个真实物理动作声文件：15组完整、男剑3/4与女剑1/4为部分原变体，龙489三音云缺实际身体，不假使它出战。
- 真实原绑定 `0101.999.0330 -> sound/M001die_1 -> sound/M005Die_1.wav` 是原表的确切别名，并不是相似文件替换；男剑401的三个真实可读原 WAV 共享明确原组，不借其他音。原 5670 MagicType 的四个**已启用**音阶段与 ActionSound 声文件集合实际没有重叠。
- 旧实际默认945阶快照的837主动阶，660有明确启用技能声，其中190阶的7种原 WAV 全在云样本、470阶样本缺，177原无启用音。本次不重写 MagicType 路由、不替这些缺失技能声音，也不猜原 NULL 音效。

## 实现边界

入口统一为原精确身体／真实武器类型／原动作码，须已经实际加载、当前动作和活动原 C3 文件均一致。401继续原普通攻击及实际自体弓射击入口。受击320仅在实际正伤事件、该身体真实320动作已经成功执行时请求：普通攻击直接允许；其他技能需同一实际cast及同阶原路线完全匹配、启用hit动作320且该阶段没有原明示声音；有明确 MagicType hit 音字段，即使本机缺件也不借身体声。周期、空伤、反射和未核特殊路线不引入新音。部分已有专项表现入口未添加额外身体声，后续只在实际事件契约逐项确认。死亡330仅本场实际defeat且同一旧在场活个体→0HP、同一body/UID，实际倒地C3成功；初始倒地、重绘、旧座位回调、借用刻意标成相同动作名的异体C3均不播。310防御/901召唤音和脚步仍待实际对应动作/真实时序明确，当前防御idle不假播310。

SoundRes多值是同一原节的真正合法备选，拒绝重复节／非法路径／同名链接冲突；音频游标独立于战斗 RNG，原选声随机次序无证，本机默认按源声明顺序循环实际可读的同组成员。部分组明确记录，缺全组静默；可开启严格完整。直接WAV条目和没有SoundRes原节而唯一同stem实体的旧兼容均有独立来源记录。精确本机路径及PCM header/数据长度校验后核SHA；实际解码的是同一SHA的原字节，旧图集音频清单过期不遮住当前本机合法原音；不跨stem借音。实际动动作音有独立有界收据，不混入原 MagicType 的 issued_sounds 计数；声音仍在现有场景独立生命周期和 KXSound 总线内，不动战斗值、AI或随机结果。

开发参数 `rules/native_action_sound.json`／`user://native_action_sound.local.json` 可通过原参数工作台设置 enabled、require_complete_variants、body_reactions。非法配置保静默，不影响明确原技能音。原数据全部保持只读。尚未接GUI音效：默认GUI/GuiLogic实际有424声字段可连到11个云真WAV；原任务按钮130-1507→22、幻兽官职130-1013→34、表情145-1096→2可作为下一独立入口。Public_CloseBtn多上下文（18/21/23/8）不能普遍套一个声；灵石商店原Shop_EmoneyShopBG没有OpenSound，禁止借VIPShop背景声。

## 实际受控验证

`tests/fx/source_action_sound_guard.gd` 使用隔离HOME（前缀kx-action-sound-），参数 `--asset-root=实际已解包目录`。实际原 SoundRes/ActionSound、C3 0003／101、用户原WAV、Godot Dummy audio stream 和受控两身体舞台，无完整游戏宿主或已有玩家档。检查全部7580键、显式扩展/变体/别名、坏文件、独立循环、严格模式、过期清单、错误SHA、实际普通非致死/致死 BattleSim.act 的真正401/320/330原音收据、拒NULL外伪补、重复倒地、同名异体动作拒绝、实际战斗RNG与HP结果原样。未测人耳或原服音频时序。

Godot 4.6 headless 实证26/26，调参CLI 28/28，参数目录3/3；既有客户端混合编码的非音频表载入仍有UTF-8兼容提示，动作音键严格ASCII，不把替换字符当作原路径。

## 独立下一检查点：三个真实 GUI ClickSound

仅实际等价的原默认皮肤控件 `ini/skin/default/GUI.ini` 原父子ID + AniSection + ClickSound 三重完全匹配：
- `130-1507 / Main_TaskBtn / 22`：原任务按钮 → SoundRes 数字段22 → 本机 `sound/Mission_open.wav`。
- `130-1013 / Main_PetOfficialBtn / 34`：原幻兽官职按钮 → 本机 `sound/shop_open.wav`（原字段虽名 shop，不能由文件名推别的商店声）。
- `145-1096 / Chat_FaceBtn / 2`：原聊天表情按钮 → 本机 `sound/Object_Click.wav`。

`audio/native_gui_sound.gd`只认上述三实际控件，不按相同图标名推广其它ID；完整数字原组和同SHA合法PCM字节才能播放，不猜数字文件、重复/冲突字段或其他近名声。独立数字解析模式严格完整，原动作模式与MagicType路径不变。现有全局KXSound管理GUI音量，不把战斗专用native_action_sound开关扩大成关闭所有GUI。实际BaseButton.pressed绑定一次，原业务回调保留，悬停、右键、拖出取消、disabled均不播；原快捷键直接业务仍独立，尚不推断原键盘声。音频节点位于当前app owner，官职页面切换释放旧HUD时可正常结束短声。源根变化不播放旧绑定；源数据重新载入请重启/重新进入正确源。其它公共Close、商城背景、窗口、声场和音乐未更改，不新增音频。

实际 `tests/fx/native_gui_sound_guard.gd -- --asset-root=用户实际解包目录`：隔离HOME、Godot Dummy真实Viewport鼠标，21/21。三原WAV真实PCM、SHA、对应源ID及同一KXSound，模拟缺原SoundRes原业务仍有效，实际重建一次、旧控件/未绑定/悬停/错误源不播放；未做完整Windows UI或人耳试听。
