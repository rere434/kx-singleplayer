# 酋长、孙悟空：普通星级命中与不懈追击

## 真实可表现原身体优先

云样本完整目录中，480酋长、443孙悟空、400海狮、101火云老道为现有真实取得且可出阵的物种。老道和孙悟空九阶原神技已接；海狮/酋长的客户端历史关联Field=6101360而官网下载目录仅霸王鳄，保留原有本机普通样板逻辑，不按同名/外观将它冒作新飞升神技。六原生中的雪猿/飞天/忍者猫当前云样本没有完整原身体，不能把真实原头像误算原动画。

这里接真正的普通星级特性而非飞升根。唯一实际 EudemonType 401800酋长 dual look480、211300孙悟空 dual look443；两物种 EudemonCharacter Character 原12节点0,5,10,20,30,40,50,60,70,80,90,92。原 EudemonCharacterExplain 对疾奔4000..4003、酋长嗅觉2900..2903均逐字段核对；MagicType原四根逐行核uSort1001、唯一I、0MP/GP、全部原主动阶段旗标0；MagicExplain确切数值与官网宝典星技相符。疾奔0★原619905301 +5%命中，5★起629905301 +10%；嗅觉0★酋长619901401 5%近身受击追击，5★起629901401 10%，孙悟空0★只有疾奔，5/10★疾奔另附5%，20★以上附10%。同一原根/同族的重复星级节点只取当前较强原根，不把一个单位两条相同追击叠为20%或15%。

原文字虽称被动，追击的nUsingType=1而命中=2；两者都不做主动按钮、不消耗MP。原追击原表的901字段真实但bHasAtk=0，不播放901。低阶619901401另有真实SkillStatus：0回合，strStatusEffect=NULL，strEventEffect=Eud_Skill_62101301_Start，eIsGoodStatus2,bShow0，状态名/说明“嗅觉灵敏”。同一Start组也被许多完全不同原技引用，生命周期、展示锚点与出场/触发含义未核，不自动播放；云样本目标树8个同名组文件均无。高阶6299014与两命中原根没有相应原Status行。没有原WAV/额外主特效、没有原创替代。实际追击只在自己的真实401普通攻击动画存在时播放本机明确普通动作适配（不冒源激发动画），不把别人的401、901或猜测共享Start事件播进去。

## 本机可配和真实身份

rules/pet_star_melee.json + user://pet_star_melee.local.json：enabled、star_basis effective_local（默认，已有确认本机评星/原普通星较高值）或raw_only；accuracy_scope all_direct（默认）或basic_only，accuracy_scale默认1；counter_damage_pct默认100（原文字普通伤害）、counter_per_round默认1。星门槛、技能来源+5/+10、5/10概率固定原表；本机制使新来源参与现有唯一一次伤害闪避抽样，扣5/10个百分点（无闪避时不硬造基础miss），不新增RNG。属本机换算公式、未知近身/反击顺序仍依已验证现有本机范围分类；命中不是无敌。

实际合法同UID有原模型、出生六维原源、独立个体行历、真实挂在pet1/pet2，是唯一准入条件。真正来源原表变动、未核星级、复制UID、换其他出生体、未拥有或借宠不获得。不会修改保存星数、训练账、HP等永久属性。技能本身通过原能力链接进入普通星级特性，不另付神技学费。不可因已有真实飞升猴而送10★。孙悟空实际已有0★，原金箍棒原22530→610015101在10★才有；443/975.c3原动作真实，但原MonkeyAttack/MonkeyHited云缺且bHasHit=0、原伤害成长数值缺证，另记未来工作。

收到一次有正HP损失的已核近身普通攻击，存活未控的真实追击者才有一次5/10%真实概率抽样；来源型追击替换当前身体已有本机通用反击机会，而非再额外插入一次。不抵消原免反判定；失败、闪避、零损、死亡、被控、未核近身、同轮已达成功上限不会递归追击。原普通伤害基数和现有减免/闪避管线，不能用防御前HP、已亡者或重复导向伪造成伤。旧通用反击仍用于其余无此已核原追击的身体。实际命中/追击事件保留来源体UID、强度、星档，以及真实随机roll/数值结果；严格表达0★孙悟空只有命中，不把已有通用单机反击宣称它原追击。

## 测试

tests/pet_star_melee_guard.gd 原表+受控47/47（两物种12节点、四根与八条特性、共享原事件、命中单抽样、5%/10%单追击、零伤/控/非近身/同轮限制、错UID、视觉结果绑定）。受控测试明确夹具，不等于实际原客户端概率或完整游戏。后续合法实际应用宿主测试另记录真实UID/来源档和实际发生的动作或未发生概率；不为随机触发强设种子或修改真实生命/星级。

- Actual cold Chief: source archive sha256 6767b10d5d974d2ff6a6a6ac0c929006207afe0dbf1de8cbdde7e6ad9aab9998, real held original egg hatched_18. Initial pre-action source-stamp rejection was caused by the field-party display copy adding id/seat keys; fixed stable source identity/star/record comparison, not an identity relaxation. Same unmodified private copy then passed 35 actual checks: source monster_480 loaded with actual own401, real owned 0★ +5% accuracy contribution on actual accepted basic attack; 21 legal QA actions and 7 real positive near hits on Chief. Natural RNG did not proc the 5% pursuit, no extra battles/retries; one ordinary enemy generic counter's 469/401 receipt is NOT the requested pet pursuit. Private action receipts SHA256 94ecdc2e4678807d5e38fc09641c0c535ee6808dcc688c0568a8d3cfcb8503ae. Both original earned archive and old star/UID/wins/silver unchanged.
- Actual cold Monkey: earlier real ascension-reward archive 35ec88743f8c0d005cacc0d27da868d8d21bab939f0394c6d972824e25727531. Four legal actions, real same original monster_443 and compatible own401, same real 0★ UID, one actual accepted attack with new +5% term, 17/17 checks; no native pursuit at 0★. SHA256 adad9ed0146de8785666011908bf3cea961cc047c05b5313143f7364679bc445. No changes to earned wins/currency/stars. Existing generic near-body Counter.monster_body only accepts a standalone MOTI header; real 443/401 has a mixed PHY header but actual UnitAvatar validates its body motion. We separated the test's actual source motion from the near-counter policy (needed for Chief only), did not widen that policy. If future Monkey earns ≥5★, original pursuit linkage is known but true melee-based response remains subject to this prior local classifier; needs separate verified mixed-model range policy before claiming actual pursuit. Headless original model/animation validation is not a Win11 pixel or audio test.
