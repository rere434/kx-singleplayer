# 春风回阳术、血煞咒、化魔咒：当前原素材能还原什么

对照了官网[蓬莱技能](https://kx.99.com/guide/mengpai/penglai.shtml)、[修罗技能](https://kx.99.com/guide/mengpai/xiuluo.shtml)，实际查看春风[图标](https://img6.99.com/kx/images/guide/mengpai/jn/jn722_07.jpg)、血煞[图标](https://img6.99.com/kx/images/guide/mengpai/jn/xlzz_06.jpg)和化魔[图标](https://img6.99.com/kx/images/guide/mengpai/jn/xlzz_07.jpg)。这是技能图标，不是原版战斗过程截图。运行时只读本机原DDS，不用官网缩图补素材。

* 5670客户端原始MagicType、SkillStatus各核36行，当前私人特效缓存的36个独立阶记录逐项对上。三个技能图标原DDS（正常、灰、满）共9份存在。各阶持续状态无strEventEffect系列，不能凭每回合倒数造一圈特效。游戏结算、状态强度、付费规定见另页original-vital-ranks。
* **春风200115**：原起手902、本体612（起手延时0，攻击延时1800ms）、接触320一拍。一律**没有原始粒子组**，并非“特效导出遗漏”；两个人物原身都有902，样本两人均缺612，不借其他施法姿势。实际原TSkill-magic.wav可解码，一次技能只发一个原声音请求。显示仅据合法的本人500神力扣账以及各友方真实的生命与法力**上限**变化，绝不是治疗或回蓝。I实际原表72MP，II–XII为140；历史官网140与本机选项分开，原表X/XI/XII加21/22/23%而官网22/24/25%。
* **血煞300000、化魔300001**：本体611、延时1000ms后按原受击320一拍。实际根中人物0001/0003都无611。各根独立的施法组、画面组及目标组按阶I/II无后缀，III/IV为_2、V/VI为_3、VII/VIII为_4、IX–XII为_5。目前这些行存在，当前样本/缓存没有可画的原组；两份原音Skill-xl-xsz.wav、Skill-xl-hmz.wav也不在样本。二者独立持续状态分别是magic500_2、magic501_2，现无可绘缓存。界面展示实际目标、生命或法力上限和剩余回合，不加伤害、不借其他门派的音画。按每一确切阶独立数原目标2/2/2/3/3/4/4/5/5/5/5/5；变身替换的身体不继承原着身层，明确保持原状态时不把新技能等级硬写为旧状态等级。
* `python tools/audit_immortal_support_media.py --asset-root "$CLIENT_ROOT" --fx-cache "$FX_CACHE"` 检实际原表、原图标、原动作/音及缓存。`godot --headless --audio-driver Dummy --path . -s tests/fx/immortal_spring_presentation.gd -- "$CLIENT_ROOT" "$FX_CACHE"` 按独立的显示输入核各阶门槛、双上限/真实原声音节拍，以及满敌阵的原阶人数。`tests/fx/vital_caps_routes.gd` 回归原四术第一阶。合成输入/无头音频请求不代表这些技能已通过真实新角色流程，真实存档验收单列；非Windows或人耳验收。

个人全量导入：Prepare-Local读取每一级自己的SkillStatus时长、持续/事件名；即使客户端只包含高阶的精确状态行、缺少I阶，也可独立收录，不拿低阶借填。春风的NULL/NULL明确不拉任何图。Prepare工具源码纳入缓存签名，更新后正常重跑即可，原客户端目录只读。
