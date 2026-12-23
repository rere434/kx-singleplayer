# 原六敏捷/命中/闪躲术视觉源

原 `MagicType.tsv` 按实际普通 I–XII 梯队逐行核对，6×12=72；原 `SkillStatus.tsv` 同样72个独立原条目均核实。**发现原阶不代表机制已开放高阶**：游戏本期仅接已经审定、实际获得的技能 I。

| 原术 | 原施法动作/命中时刻 | 原I阶施法 / 全屏 / 定点 | 原独立持续组（EventEffect=NULL） | 原音 |
|---|---|---|---|---|
|200009 清风咒|612 / 1800ms|magic_fz_discharge / magic_200009_screen / magic_200009_hit|magic609_2|skill-pl-qfz.wav，样本缺|
|200010 神目如电|612 / 1800ms|magic_fz_discharge / magic_200010_screen / magic_200010|magic610_2|skill-pl-smrd.wav，样本缺|
|200011 云体风身|612 / 1800ms|magic_fz_discharge / magic_200011_screen / magic_200011|magic611_2|skill-pl-ytfs.wav，样本缺|
|300009 迟缓咒|611 / 1000ms / 受体320|conjure-xiuluo / magic_300009_screen / magic_300009|magic509_2|skill-xl-cyz.wav，样本缺|
|300010 扰心咒|611 / 1000ms / 受体320|conjure-xiuluo / magic_300010_screen / magic_300010|magic510_2|skill-xl-rxz.wav，样本缺|
|300011 迷魂咒|611 / 1000ms / 受体320|conjure-xiuluo / magic_300011_screen / magic_300011|magic511_2|TSkill-magic2.wav，实际原音存在|

每个原术均一命中拍，原 I–II 共名组，III–IV 后缀_2、V–VI _3、VII–VIII _4、IX–XII _5；清风的命中例外是 **magic_200009_hit2/3/4/5（没有下划线）**。所有阶固定上述 SkillStatus 持续原组，原持续量2,2,2,3,3,4,4,5,5,5,5,5。独立周期原组均NULL。当前已解包样本六术所有原演出组都缺，不用其他原资源伪造；独迷魂本身有原音，按其原源播放。原受体动作320只有真实合法受体且相应自身原动作存在时尝试，不借身体。

施法/状态提示取自实际 simulator 事件，命中与闪躲的原有参数标示和真实判定百分点分开；敏捷展示实际前后速度和下轮生效，不改变当前行动顺序。真实唯一未命中/闪避事件只显示实际最终判定概率，若有内丹及本术属性联合作用也只一个真实结果；不另造动作或第二次概率掷骰。不把闪避当触发原属性技能演出。

`tests/fx/attribute_skill_routes.gd` 检测72个原阶演出与72个独立原状态源、真实符号/实际百分点和速度字段、单拍、原音、有缺件提示和真实状态生命周期。临时8×8路由标记仅验证未来同名原组接入，绝非原游戏美术。正式真实战斗另测。
