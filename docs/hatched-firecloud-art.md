# 孵化火云老道与已有神技接线（M21）

玩家从真实孵化目录选择火云老道200110，蛋物品10200110、原外观101。新生不送样例队的无关法术；有自己的出生登记、储备与出征。原技能教学的首胜、36银和明确确认门槛不变，默认只开放一级。本机教学不等同官服飞升，不同个体不因同名字、同外观共享已学课程。

## 已有原依据和缺件
- [官网火云幻兽宝典](https://kx.99.com/guide/petbd/pet.shtml?pid=28)及[内丹技能资料](https://kx.99.com/guide/feature/ndjn904.shtml)供身份/养成参照。孵化界面参照[官方换蛋攻略](https://kx.99.com/guide/feature/huandan.shtml)所示孵化所布局，普通战布局沿用已核对[官网副本实拍](https://img6.99.com/kx/images/guide/task/2014/fb/1.jpg)。没有该招实际原客户端演出视频，不以这些截图证明施放动作。
- SynPetEgg.ini、BuyEggType.ini、ItemType.tsv 与原物种及怪物表互证火云蛋→物种。EudemonType.ini 指向6101374；MagicType.tsv、MagicExplain.ini、SkillStatus.tsv 三方核对一级500MP、两个敌人受伤+10%持续2回合，不直接打血。基准伤害、第二目标、计时刷新沿用既有注明的本机规则；后续阶的数据不代表已开放，五阶起的描述为三目标，与当前双敌本机玩法不混称。
- ani/Magic.Ani 对应正常与灰态DDS均在本机样本。原技能动作950在对应101模型目录缺失，其他物种950、401、949不是这一招的证据。原施放组 conjure-devil、受击组 conjure_normal 均未取得；原状态表另引用 buff_544，本样本也无，未实现其原状态粒子。仅真实双敌易伤浮字是本机提示层。九阶的原声音和镜头列均为NULL，未找到对应独立声音或镜头路径，不加虚假音轨或EC。
- 对原5670样本用现有 tools/fx_prepare.py --root <资料根> --cache <本机缓存> --skills 6101374 --portable 实际运行，目标2组均返回 source_group_missing，ready=0。用户若提供已获合法授权的完整明文C3原组，现有缓存器及技能本体读取会按原组和当前阶次播放已核网格/纹理，无需新替代素材。尚不代表 buff_544 自动具备持续状态粒子。

## 独立回归
运行 TMPDIR=<可写临时目录> GODOT=<Godot4.6> sh tests/hatched_firecloud_art.sh --asset-root=<原素材根> --fx-cache=<本机缓存> 。
测试从空档开始、正常打赢两场才能购蛋与学技；只在测试私有目录把孵化等待设2秒，没有修改正式配置、货币、战斗属性或状态。接真实法术菜单、目标信号及实际事件，检查无野捕新增、同种其他个体不学习、冷重启保存、缺素材时没有替代演出。不是Windows图像/人工听感验收。
