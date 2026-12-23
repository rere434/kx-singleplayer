# 做玩家界面的第一步：先找原游戏的对应图片

此规则也回查已有界面。先搜找与功能相同的原界面，再定交互、布局、原图名和资源映射。官网指南/公告优先，历史玩家截图其次。官网网页本身不是游戏 UI；装饰图不是截图；取得底板不等于证明在屏幕上的全局位置。打不开、只找到其他窗口、跨版本未定、缺原素材都记在差异栏，采用暂定设计时让玩家知道。外部素材只作为私用对照，不上传原图；源代码记录网页链接、版本/核查日期、局部原资源路径及绑定方式。

**核查收集日期：2026-12-23。** 该日是查阅时间，不等于截图制作或客户端编译时间。各工位交付时附原图、相同功能和尽量相同取景的真正 Godot 截图、截图运行平台和偏差。自动测试的节点断言不能代替截图。

|功能|来源与内容|这轮要纠正什么|
|---|---|---|
|地图HUD/场景热区|[官网游戏界面](https://kx.99.com/guide/intro/character_info.shtml)、[旧版整屏](https://img6.99.com/kx/img/2010/07/02/interface01.gif)、[基本操作](https://kx.99.com/guide/intro/opreate.shtml)|实看官图669×442原文件：左侧贯高聊天栏，方形小地图在左上偏内，人物及幻兽条在右上，下缘快捷带。纠正了初看缩略图将左右和地图轮廓看反的问题。[寻路500×375](https://img6.99.com/kx91/images/guide/feature/zdxl1127_1_1.jpg)证明右侧菜单不是同图右上圆地图的证据。|
|NPC对话|[官方新手路线](https://kx.99.com/guide/data/quest01_10.shtml)、[NPC立绘与横向对白](https://img8.99.com/kx/2012/03/26/2.jpg)、[说明菜单/继续任务的对白](https://img8.99.com/kx/2012/03/26/3.jpg)|立绘在左、桃色底框文字和可选项；这两张都不是日志整窗截图。|
|下令/战斗演出|[官方下令图](https://img6.99.com/kx/images/guide/task/2014/fb/1.jpg)、[演出图](https://img6.99.com/kx/images/guide/task/2014/fb/2.jpg)|敌左上、我右下；右上小指令板，演出时收起。点目标须进入真实战斗逻辑。|
|幻兽出征、牢笼|[官方案例](https://img8.99.com/kx/images/guide/pet/2014/2.jpg)、[详表](ui-pets-reference.md)|主副横排、头像横栏、各笼位对应放出，人数/槽位按实际实现，不虚报五队。|
|属性幻化|[官方指南](https://kx.99.com/guide/pet/huanhua.shtml)、[整窗](https://img6.99.com/kx/images/guide/pet/huanhua/huanhua04.jpg)、[复刻边界](ui-fusion-reference.md)|左主宠原模型，右2×2副宠/加成，下方原头像、消耗品；明确不可逆动作。|
|人物/装备/行囊|[官方保育员页面](https://kx.99.com/guide/pet/byy.shtml)、[真实人物面板](https://img6.99.com/kx/images/guide/pet/byy/byy_01.jpg)、[官网交易说明右窗里的实际背包](https://img6.99.com/kx/images/guide/feature/jyxt/jy_06.jpg)|人物原形在中央，两侧装备位、等级与状态置下；背包右窗八列五排、底部币种，左边的交易窗不能当成NPC商店；背包与人物窗分开，不虚构装备位实装。|
|人物配点|[官网属性分配](https://kx.99.com/guide/feature/attribute_sys.shtml)、[人物装备和配点方案](https://img6.99.com/kx/images/guide/feature/character/attribute01.jpg)、[幻兽配点对照](https://img6.99.com/kx/images/guide/feature/character/attribute05.jpg)、[原表与差异](player-growth.md)|先实看人物/幻兽两张图；左人物右配点，五项加减、方案自动/手动。幻兽的图不当成人物截图。|
|任务日志|[2009年3月历史攻略](https://kx.17173.com/content/2009-03-26/20090326114244492.shtml)、[当时整窗](https://images.17173cdn.com/2009/kx/2009/03/26/20090326114335564.jpg)、[参照/边界](ui-reference-codex-quests.md)|三签、左列表右详情、继续任务导航；本机已有 Mission 面板底图，再核搭配版本。受领资格与客户端目录严格分开。|
|捕捉图鉴与官网宝典|[官网宝典目录](https://kx.99.com/guide/petbd/mulu.shtml)、[区别](ui-reference-codex-quests.md)|区分游戏内捕捉登记与辅助资料，不能把124条官方目录当玩家已捕获。游戏内完整图如未实见则保留缺项。|
|NPC商店|[官网NPC/陈列入口](https://kx.99.com/iframe/all_npc.shtml)|已核对[官网老贾杂货铺实际截图](https://img8.99.com/kx/images/guide/modify/equipmentbind02.jpg)：棕桃色背景、5列×4行、悬浮物品显示价格/用途。只能证明这张图的窗口与永恒之符1金币，不能因此推出饰品商货架、其他物价或其余按钮。|

同一功能若只能用替代布局，应持续保留本机资源来源信息、材料缺失报告和可替换位置。版本/来源冲突时不裁剪到看起来一致而隐藏不同。

新增玩法从对应证据入手：药鼎参照[官网2013年炼丹的窗口图](https://img6.99.com/kx/images/guide/task/2013/ldxt/image004.jpg)，保留左边丹方、右边丹炉及材料格；不能把该图截图中的益血丹参数当手头四张丹方。单机驯兽委托不是原游戏功能，放笼、出征和战斗分别参照[宠物原窗](ui-pets-reference.md)与[战斗原窗](ui-battle-reference.md)，不能称其排版是原服活动。打鱼鳞的任务复用有原图的[任务簿](ui-reference-codex-quests.md)、[NPC对白](ui-npc-reference.md)和战斗界面；目前没有找到这条任务过程的完整历史截图，任务名称/格点/道具来源于本机原表，不靠截图推断。

M9：创建人物以[官方完整创建步骤](https://kx.99.com/guide/intro/create.shtml)与当中的人物、命名/宠物原图为首要参考；[2012年17173试玩](https://newgame.17173.com/news/12112012/152114657_all.shtml?_platform=PC)只作历史佐证，不以五大人物覆盖本机六门派原生宠关系。蓬莱术法页以本机实际两张原树底板（辅助/治疗）、职业/术法索引、官方门派内容为主；2012试玩虽有“技能可直接学习”题注，但没有把未成功看到的整窗截图标成视觉验收。详见[建角](role-creation.md)、[门派修习](school-training.md)。

M10：蜀山和罗刹的门派页分别核对[官方蜀山技能](https://kx.99.com/guide/mengpai/sushan.shtml)、[官方罗刹技能](https://kx.99.com/guide/mengpai/luocha.shtml)和本机原树皮肤及物理槽位。人物装备通往技能页有[2008历史资料](https://games.sina.com.cn/o/z/kx/2008-12-23/1755310459.shtml)，该文没有展示这两页完整技能树，未核槽位采用清楚的离线列表，不是像素复刻。新手详单配原任务窗口与官网引路页，人物归档和继续按钮是单机导航，无原端登录功能或复刻登录器的主张。原生宠当前星级、内丹与学习技能严格分栏：[原详细资料窗口](https://img8.99.com/kx/images/guide/modify/pet_panel/pet_operation05.jpg)确见左侧模型、多阶段外形缩略图、右侧当前资质；[原技能学习界面](https://img6.99.com/kx/images/guide/task/2013/hsjnts/04.jpg)是左技能列表和右侧说明，不是普通星级特性页本身。两张官网图都已实际打开，仅保存引用处，不同步原图。

M11：查[原界面说明](https://kx.99.com/guide/)与已实看的2010版HUD结构，用当前本机 `ini/skin/default/GUI.ini`、`ani/Control.Ani::Main_SkillTreeBtn` 和实际的 `data/interface/Main/Flash/SkillTreeBtnNormal.dds` 核对主界面的技能树按钮。新档探索可一键到本门页；不另造老师NPC，费用为单机配置。底栏重排及确认步骤并不宣称与2010版像素相同。三派具体槽位、图标与缺项见[三门修习](three-schools.md)、[演出核验](three-school-fx.md)。

M12：普通杂货按上表的老贾真截图五列四行，货物和能使用的药从本地 `Shop0` 与物品表核对；[可买项目和缺图](grocery-shop.md)。人物配点仍以官网人物配点原窗和本地方案表为准，六派给出27条门派—方案关系，不是27套完全不同的配方。[本机原图游览](local-map-tour.md)沿用已实看的官网寻路层次，单机新增地图索引不是原版曾有的选图窗。[六个本机存档](local-save-slots.md)为离线辅助功能，不造原作登录器或冒称原服角色列表。
