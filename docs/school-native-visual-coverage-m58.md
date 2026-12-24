# 普通门派原生施法视觉资源实盘点（M58）

实际规则载入允许的 67 个普通门派根（主动 55、被动 12），合法 501 阶（主动 415、被动 86）。不是原始全表中的所有ID，也不包含宠技能、宝物、训练特例及未经开放的原变量。

- 主动合法阶：全原组完整 50；至少一组有可绘图集 110（包含前者）；有原组引用但全不可绘 293；原表无启用组 12。
- 实际启用音频引用的主动阶 365，全部原文件存在 119；原表无启用音 50（不是缺件）。
- 去重原组 214：完整(9)、有源缺可绘材质(1)、缺源(204)；去重原音 40：有原音(7)、缺原音(33)。
- 每个已准入的源路线均重新从原MagicType解析，严格与缓存对应GRADE一致；实际规则存有route_proof时也逐行一致。“完整”仅表示当前本机烘焙器有图集且没有报告缺层/解析错；不意味着全部纹理绑定已证明同名原件，也不等于恢复所有原生骨骼、相机、轨迹、受击节奏或人耳播放。原音“有”只指真实原文件存在，实际技能演出特例由真宿主测试另证。

## 主动（合法等级相同路线范围已合并）
| 门派 | 术式 | 已准入阶 | 按阶实际源组 / 原音 |
|---|---|---|---|
| 蜀山 | 飞仙剑阵 100001 | 1–12 | 1–12阶：lineupchange(完整) / sound/skill-fxjz.wav(有原音) |
| 蜀山 | 御剑术 100003 | 1–12 | 1–12阶：magic_100003_1(完整)、magic_100003_3(有源缺可绘材质) / sound/skill-yjs.wav(缺原音) |
| 蜀山 | 驭兽术 100007 | 1–12 | 1–12阶：shhill_raw(缺源)、shhill_scre(完整)、shhill_all(缺源)、shhill_floor(缺源)、shhill_si(完整) / 原表空 |
| 蜀山 | 万剑诀 100701 | 1–12 | 1–12阶：magic_100003_1(完整)、magic_100003_3(有源缺可绘材质) / sound/skill-ss-t-wjj.wav(缺原音) |
| 蓬莱 | 易筋洗髓 200000 | 1–12 | 1–2阶：magic_fz_discharge(缺源)、magic_200000_screen(缺源)、magic_200000(缺源) / sound/skill-pl-yjxs.wav(缺原音)；3–4阶：magic_fz_discharge_2(缺源)、magic_200000_screen_2(缺源)、magic_200000_2(缺源) / sound/skill-pl-yjxs.wav(缺原音)；5–6阶：magic_fz_discharge_3(缺源)、magic_200000_screen_3(缺源)、magic_200000_3(缺源) / sound/skill-pl-yjxs.wav(缺原音)；7–8阶：magic_fz_discharge_4(缺源)、magic_200000_screen_4(缺源)、magic_200000_4(缺源) / sound/skill-pl-yjxs.wav(缺原音)；9–12阶：magic_fz_discharge_5(缺源)、magic_200000_screen_5(缺源)、magic_200000_5(缺源) / sound/skill-pl-yjxs.wav(缺原音) |
| 蓬莱 | 六识神通 200001 | 1–12 | 1–2阶：magic_fz_discharge(缺源)、magic_200001_screen(缺源)、magic_200001_hit(缺源) / sound/skill-pl-lsst.wav(缺原音)；3–4阶：magic_fz_discharge_2(缺源)、magic_200001_screen_2(缺源)、magic_200001_hit2(缺源) / sound/skill-pl-lsst.wav(缺原音)；5–6阶：magic_fz_discharge_3(缺源)、magic_200001_screen_3(缺源)、magic_200001_hit3(缺源) / sound/skill-pl-lsst.wav(缺原音)；7–8阶：magic_fz_discharge_4(缺源)、magic_200001_screen_4(缺源)、magic_200001_hit4(缺源) / sound/skill-pl-lsst.wav(缺原音)；9–12阶：magic_fz_discharge_5(缺源)、magic_200001_screen_5(缺源)、magic_200001_hit5(缺源) / sound/skill-pl-lsst.wav(缺原音) |
| 蓬莱 | 神兵护法 200005 | 1–12 | 1–2阶：magic_fz_discharge(缺源)、magic_200005_screen(缺源)、magic_200005(缺源) / sound/skill-pl-sbfh.wav(缺原音)；3–4阶：magic_fz_discharge_2(缺源)、magic_200005_screen_2(缺源)、magic_200005_2(缺源) / sound/skill-pl-sbfh.wav(缺原音)；5–6阶：magic_fz_discharge_3(缺源)、magic_200005_screen_3(缺源)、magic_200005_3(缺源) / sound/skill-pl-sbfh.wav(缺原音)；7–8阶：magic_fz_discharge_4(缺源)、magic_200005_screen_4(缺源)、magic_200005_4(缺源) / sound/skill-pl-sbfh.wav(缺原音)；9–12阶：magic_fz_discharge_5(缺源)、magic_200005_screen_5(缺源)、magic_200005_5(缺源) / sound/skill-pl-sbfh.wav(缺原音) |
| 蓬莱 | 天风护体 200007 | 1–12 | 1–2阶：magic_fz_discharge(缺源)、magic_200007_screen(缺源)、magic_200007(缺源) / sound/skill-pl-tfht.wav(缺原音)；3–4阶：magic_fz_discharge_2(缺源)、magic_200007_screen_2(缺源)、magic_200007_2(缺源) / sound/skill-pl-tfht.wav(缺原音)；5–6阶：magic_fz_discharge_3(缺源)、magic_200007_screen_3(缺源)、magic_200007_3(缺源) / sound/skill-pl-tfht.wav(缺原音)；7–8阶：magic_fz_discharge_4(缺源)、magic_200007_screen_4(缺源)、magic_200007_4(缺源) / sound/skill-pl-tfht.wav(缺原音)；9–12阶：magic_fz_discharge_5(缺源)、magic_200007_screen_5(缺源)、magic_200007_5(缺源) / sound/skill-pl-tfht.wav(缺原音) |
| 蓬莱 | 清风咒 200009 | 1–1 | 1阶：magic_fz_discharge(缺源)、magic_200009_screen(缺源)、magic_200009_hit(缺源) / sound/skill-pl-qfz.wav(缺原音) |
| 蓬莱 | 神目如电 200010 | 1–1 | 1阶：magic_fz_discharge(缺源)、magic_200010_screen(缺源)、magic_200010(缺源) / sound/skill-pl-smrd.wav(缺原音) |
| 蓬莱 | 云体风身 200011 | 1–1 | 1阶：magic_fz_discharge(缺源)、magic_200011_screen(缺源)、magic_200011(缺源) / sound/skill-pl-ytfs.wav(缺原音) |
| 蓬莱 | 祛邪术 200012 | 1–1 | 1阶：magic_fz_discharge(缺源)、magic_200012(缺源) / sound/tskill-magic.wav(有原音) |
| 蓬莱 | 灵血心诀 200020 | 1–12 | 1–2阶：magic_zl_discharge(缺源)、magic_200020(缺源) / sound/skill-pl-xlxj.wav(缺原音)；3–4阶：magic_zl_discharge_2(缺源)、magic_200020_2(缺源) / sound/skill-pl-xlxj.wav(缺原音)；5–6阶：magic_zl_discharge_3(缺源)、magic_200020_3(缺源) / sound/skill-pl-xlxj.wav(缺原音)；7–8阶：magic_zl_discharge_4(缺源)、magic_200020_4(缺源) / sound/skill-pl-xlxj.wav(缺原音)；9–12阶：magic_zl_discharge_5(缺源)、magic_200020_5(缺源) / sound/skill-pl-xlxj.wav(缺原音) |
| 蓬莱 | 先天愈伤术 200022 | 1–12 | 1–2阶：magic_zl_discharge(缺源)、magic_200022_screen(缺源)、magic_200022(缺源) / sound/skill-pl-xtyss.wav(缺原音)；3–4阶：magic_zl_discharge_2(缺源)、magic_200022_screen_2(缺源)、magic_200022_2(缺源) / sound/skill-pl-xtyss.wav(缺原音)；5–6阶：magic_zl_discharge_3(缺源)、magic_200022_screen_3(缺源)、magic_200022_3(缺源) / sound/skill-pl-xtyss.wav(缺原音)；7–8阶：magic_zl_discharge_4(缺源)、magic_200022_screen_4(缺源)、magic_200022_4(缺源) / sound/skill-pl-xtyss.wav(缺原音)；9–12阶：magic_zl_discharge_5(缺源)、magic_200022_screen_5(缺源)、magic_200022_5(缺源) / sound/skill-pl-xtyss.wav(缺原音) |
| 蓬莱 | 玉清心诀 200024 | 1–12 | 1–2阶：magic_zl_discharge(缺源)、magic_200024(缺源) / sound/skill-pl-yqxj.wav(缺原音)；3–4阶：magic_zl_discharge_2(缺源)、magic_200024_2(缺源) / sound/skill-pl-yqxj.wav(缺原音)；5–6阶：magic_zl_discharge_3(缺源)、magic_200024_3(缺源) / sound/skill-pl-yqxj.wav(缺原音)；7–8阶：magic_zl_discharge_4(缺源)、magic_200024_4(缺源) / sound/skill-pl-yqxj.wav(缺原音)；9–12阶：magic_zl_discharge_5(缺源)、magic_200024_5(缺源) / sound/skill-pl-yqxj.wav(缺原音) |
| 蓬莱 | 召魂术 200032 | 1–12 | 1–2阶：magic_200032(缺源) / sound/tskill-magic.wav(有原音)；3–4阶：magic_200032_2(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音)；5–6阶：magic_200032_3(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音)；7–8阶：magic_200032_4(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音)；9–12阶：magic_200032_5(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音) |
| 蓬莱 | 九天甘露术 200083 | 1–5 | 1–2阶：magic_zl_discharge(缺源)、magic_200020(缺源) / sound/skill-pl-xlxj.wav(缺原音)；3–4阶：magic_zl_discharge_2(缺源)、magic_200020_2(缺源) / sound/skill-pl-xlxj.wav(缺原音)；5阶：magic_zl_discharge_3(缺源)、magic_200020_3(缺源) / sound/skill-pl-xlxj.wav(缺原音) |
| 蓬莱 | 春风回阳术 200115 | 1–12 | 1–12阶：原表空 / sound/tskill-magic.wav(有原音) |
| 蓬莱 | 星焰焚魔 200640 | 1–12 | 1–2阶：magic_cd_discharge(缺源)、magic_200640_screen(缺源)、magic_200640(缺源) / sound/skill-pl-xyfm.wav(缺原音)；3–4阶：magic_cd_discharge_2(缺源)、magic_200640_screen_2(缺源)、magic_200640_2(缺源) / sound/skill-pl-xyfm.wav(缺原音)；5–6阶：magic_cd_discharge_3(缺源)、magic_200640_screen_3(缺源)、magic_200640_3(缺源) / sound/skill-pl-xyfm.wav(缺原音)；7–8阶：magic_cd_discharge_4(缺源)、magic_200640_screen_4(缺源)、magic_200640_4(缺源) / sound/skill-pl-xyfm.wav(缺原音)；9–12阶：magic_cd_discharge_5(缺源)、magic_200640_screen_5(缺源)、magic_200640_5(缺源) / sound/skill-pl-xyfm.wav(缺原音) |
| 修罗 | 血煞咒 300000 | 1–12 | 1–2阶：conjure-xiuluo(缺源)、magic_300000_screen(缺源)、magic_300000(缺源) / sound/skill-xl-xsz.wav(缺原音)；3–4阶：conjure-xiuluo_2(缺源)、magic_300000_screen_2(缺源)、magic_300000_2(缺源) / sound/skill-xl-xsz.wav(缺原音)；5–6阶：conjure-xiuluo_3(缺源)、magic_300000_screen_3(缺源)、magic_300000_3(缺源) / sound/skill-xl-xsz.wav(缺原音)；7–8阶：conjure-xiuluo_4(缺源)、magic_300000_screen_4(缺源)、magic_300000_4(缺源) / sound/skill-xl-xsz.wav(缺原音)；9–12阶：conjure-xiuluo_5(缺源)、magic_300000_screen_5(缺源)、magic_300000_5(缺源) / sound/skill-xl-xsz.wav(缺原音) |
| 修罗 | 化魔咒 300001 | 1–12 | 1–2阶：conjure-xiuluo(缺源)、magic_300001_screen(缺源)、magic501_1(缺源) / sound/skill-xl-hmz.wav(缺原音)；3–4阶：conjure-xiuluo_2(缺源)、magic_300001_screen_2(缺源)、magic501_1_2(缺源) / sound/skill-xl-hmz.wav(缺原音)；5–6阶：conjure-xiuluo_3(缺源)、magic_300001_screen_3(缺源)、magic501_1_3(缺源) / sound/skill-xl-hmz.wav(缺原音)；7–8阶：conjure-xiuluo_4(缺源)、magic_300001_screen_4(缺源)、magic501_1_4(缺源) / sound/skill-xl-hmz.wav(缺原音)；9–12阶：conjure-xiuluo_5(缺源)、magic_300001_screen_5(缺源)、magic501_1_5(缺源) / sound/skill-xl-hmz.wav(缺原音) |
| 修罗 | 化兵咒 300005 | 1–3 | 1–2阶：conjure-xiuluo(缺源)、magic_300005_screen(缺源)、magic_300005(缺源) / 原表空；3阶：conjure-xiuluo_2(缺源)、magic_300005_screen_2(缺源)、magic_300005_2(缺源) / 原表空 |
| 修罗 | 迟缓咒 300009 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300009_screen(缺源)、magic_300009(缺源) / sound/skill-xl-cyz.wav(缺原音) |
| 修罗 | 扰心咒 300010 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300010_screen(缺源)、magic_300010(缺源) / sound/skill-xl-rxz.wav(缺原音) |
| 修罗 | 迷魂咒 300011 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300011_screen(缺源)、magic_300011(缺源) / sound/tskill-magic2.wav(有原音) |
| 修罗 | 游魂术 300026 | 1–1 | 1阶：conjure-xiuluo(缺源)、skill064(缺源) / 原表空 |
| 修罗 | 凶兽封灵 300027 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300027_screen(缺源)、magic_300027(缺源) / sound/skill-xl-xsfl.wav(缺原音) |
| 修罗 | 凶兽啸天 300028 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300028_screen(缺源)、magic_300028(缺源) / sound/skill-xl-xsxt.wav(缺原音) |
| 修罗 | 血毒术 300042 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300043(缺源) / sound/skill-xds.wav(缺原音) |
| 修罗 | 嗜血大法 300043 | 1–12 | 1–2阶：conjure-xiuluo(缺源)、magic_300043_hit(缺源)、magic_300042_beat(缺源) / sound/skill-xl-sxdf.wav(缺原音)；3–4阶：conjure-xiuluo_2(缺源)、magic_300043_hit(缺源)、magic_300042_beat(缺源) / sound/skill-xl-sxdf.wav(缺原音)；5–6阶：conjure-xiuluo_3(缺源)、magic_300043_hit(缺源)、magic_300042_beat(缺源) / sound/skill-xl-sxdf.wav(缺原音)；7–8阶：conjure-xiuluo_4(缺源)、magic_300043_hit(缺源)、magic_300042_beat(缺源) / sound/skill-xl-sxdf.wav(缺原音)；9–12阶：conjure-xiuluo_5(缺源)、magic_300043_hit(缺源)、magic_300042_beat(缺源) / sound/skill-xl-sxdf.wav(缺原音) |
| 修罗 | 烈风蚀骨 300054 | 1–1 | 1阶：magic_300054(缺源)、magic_300054_hit(缺源)、magic_300042_beat(缺源) / sound/skill-xl-lfsg.wav(缺原音) |
| 修罗 | 魔血化骨 300067 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300007_screen(缺源)、magic_300007(缺源) / sound/skill-mxhg.wav(缺原音) |
| 修罗 | 群魔袭 300072 | 1–1 | 1阶：conjure-dnfg_5(缺源)、xlskill_sc(缺源)、xlskill_at(缺源)、xlskill_be(缺源) / 原表空 |
| 修罗 | 天魔术 300075 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300028_screen(缺源)、magic_300028(缺源) / sound/skill-xl-xsxt.wav(缺原音) |
| 修罗 | 锁石术 300076 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300027_screen(缺源)、magic_300027(缺源) / sound/skill-xl-xsfl.wav(缺原音) |
| 修罗 | 回魂术 300078 | 1–9 | 1–2阶：magic_200032(缺源) / sound/tskill-magic.wav(有原音)；3–4阶：magic_200032_2(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音)；5–6阶：magic_200032_3(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音)；7–8阶：magic_200032_4(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音)；9阶：magic_200032_5(缺源)、magic_200032(缺源) / sound/tskill-magic.wav(有原音) |
| 修罗 | 凶兽离魂 300526 | 1–1 | 1阶：conjure-xiuluo(缺源)、magic_300526_screen(缺源)、magic_300526_hit(缺源) / sound/skill-xl-xslh.wav(缺原音) |
| 禅宗 | 虎煞袭 400001 | 1–12 | 1–2阶：beat_301(完整) / sound/skill-mz-hsx.wav(缺原音)；3–4阶：beat_301_2(缺源) / sound/skill-mz-hsx.wav(缺原音)；5–6阶：beat_301_3(缺源) / sound/skill-mz-hsx.wav(缺原音)；7–8阶：beat_301_4(缺源) / sound/skill-mz-hsx.wav(缺原音)；9–12阶：beat_301_5(缺源) / sound/skill-mz-hsx.wav(缺原音) |
| 禅宗 | 天雷返 400020 | 1–1 | 1阶：cardshow01(缺源)、magic_400020_store(缺源) / sound/skill-mz-tlf.wav(缺原音) |
| 禅宗 | 猛虎破 400027 | 1–12 | 1–2阶：beat_300_1(缺源) / sound/skill-mhp.wav(缺原音)；3–4阶：beat_300_2(缺源) / sound/skill-mhp.wav(缺原音)；5–6阶：beat_300_3(缺源) / sound/skill-mhp.wav(缺原音)；7–8阶：beat_300_4(缺源) / sound/skill-mhp.wav(缺原音)；9–12阶：beat_300_5(缺源) / sound/skill-mhp.wav(缺原音) |
| 禅宗 | 横扫千军 400028 | 1–12 | 1–2阶：magic_308_1(缺源)、beat_308(缺源) / sound/skill-hsqj.wav(有原音)；3–4阶：magic_308_1_2(缺源)、beat_308_2(缺源) / sound/skill-hsqj.wav(有原音)；5–6阶：magic_308_1_3(缺源)、beat_308_3(缺源) / sound/skill-hsqj.wav(有原音)；7–8阶：magic_308_1_4(缺源)、beat_308_4(缺源) / sound/skill-hsqj.wav(有原音)；9–12阶：magic_308_1_5(缺源)、beat_308_5(缺源) / sound/skill-hsqj.wav(有原音) |
| 禅宗 | 飓风狂袭 400032 | 1–12 | 1–12阶：magic_308_1_5(缺源)、radial(缺源)、trump910003_dragon(缺源)、godhand_b_all(缺源) / sound/skill-hsqj.wav(有原音) |
| 禅宗 | 苍宇流星 400304 | 1–1 | 1阶：magic_304(缺源)、beat_304(缺源) / sound/skill-mz-cylx.wav(缺原音) |
| 禅宗 | 断念佛光 400306 | 1–1 | 1阶：magic_400306_beat(缺源) / sound/skill-mz-dnfg.wav(缺原音) |
| 望月 | 火雨流星 500006 | 1–12 | 1–2阶：magic_406(缺源)、beat_shot(缺源) / sound/skill-wjcx.wav(缺原音)；3–4阶：magic_406_2(缺源)、beat_shot(缺源) / sound/skill-wjcx.wav(缺原音)；5–6阶：magic_406_3(缺源)、beat_shot(缺源) / sound/skill-wjcx.wav(缺原音)；7–8阶：magic_406_4(缺源)、beat_shot(缺源) / sound/skill-wjcx.wav(缺原音)；9–12阶：magic_406_5(缺源)、beat_shot(缺源) / sound/skill-wjcx.wav(缺原音) |
| 望月 | 暗影噬魂 500052 | 1–12 | 1–12阶：charharb(缺源)、surfcond_lower(缺源)、surfcond_screen(缺源)、moonattack(缺源)、moon_hit(缺源)、backtrack(缺源) / 原表空 |
| 望月 | 六合箭 501001 | 1–12 | 1–4阶：magic_501001_3(缺源)、magic_lhj_hit_3(缺源) / sound/skill-wy-lhj.wav(缺原音)；5–8阶：magic_501001_4(缺源)、magic_lhj_hit_4(缺源) / sound/skill-wy-lhj.wav(缺原音)；9–12阶：magic_501001_5(缺源)、magic_lhj_hit_5(缺源) / sound/skill-wy-lhj.wav(缺原音) |
| 望月 | 万箭穿心 501003 | 1–12 | 1–4阶：magic_wjcx_arrow_3(缺源)、beat_shot(缺源) / sound/skill-wy-t-wjcx.wav(缺原音)；5–8阶：magic_wjcx_arrow_4(缺源)、beat_shot(缺源) / sound/skill-wy-t-wjcx.wav(缺原音)；9–12阶：magic_wjcx_arrow_5(缺源)、beat_shot(缺源) / sound/skill-wy-t-wjcx.wav(缺原音) |
| 望月 | 冰冻陷阱 501224 | 1–9 | 1–9阶：conjure-moon(缺源) / 原表空 |
| 望月 | 阳炎陷阱 501225 | 1–9 | 1–9阶：conjure-moon(缺源) / sound/skill-yyxj.wav(缺原音) |
| 罗刹 | 饮血之刃 600003 | 1–12 | 1–12阶：bloodknife(完整) / sound/skill-xixue.wav(有原音) |
| 罗刹 | 幻雷之刃 600005 | 1–12 | 1–12阶：100knife1_conjure(完整)、100knife1_atk(完整) / sound/skill-ltzr.wav(有原音) |
| 罗刹 | 雷霆之刃 600006 | 1–12 | 1–12阶：100knife1_conjure(完整)、twilightdance_hit(完整) / sound/skill-ltzr.wav(有原音) |
| 罗刹 | 百影之刃 600007 | 1–12 | 1–12阶：100knife1_conjure(完整)、shadowkill(缺源) / sound/skill-byzr.wav(有原音) |
| 罗刹 | 绝命之刃 600008 | 1–12 | 1–12阶：vastlife_conjure(缺源)、bloodknife(完整) / 原表空 |

## 被动：原始未启用主动stub不计入上表、不播放
| 门派 | 术式 | 已准入阶 | 原始stub字段（仅供辨认） |
|---|---|---|---|
| 蜀山 | 天机心法 100708 | 1–12 | 1–12阶：magic_303(缺源)、beat_303(缺源) / 原表空 |
| 蜀山 | 千金聚散 100709 | 1–12 | 1–12阶：magic_303(缺源)、beat_303(缺源) / 原表空 |
| 蓬莱 | 海纳百川 200041 | 1–1 | 1阶：lineupchange(完整) / sound/tskill-magic.wav(有原音) |
| 蓬莱 | 灵兽心诀 200082 | 1–12 | 1–2阶：magic_fz_discharge(缺源)、magic_200008_screen(缺源)、eudsty_ro(缺源) / sound/skill-pl-xyfm.wav(缺原音)；3–4阶：magic_fz_discharge_2(缺源)、magic_200008_screen_2(缺源)、eudsty_ro(缺源) / sound/skill-pl-xyfm.wav(缺原音)；5–6阶：magic_fz_discharge_3(缺源)、magic_200008_screen_3(缺源)、eudsty_ro(缺源) / sound/skill-pl-xyfm.wav(缺原音)；7–8阶：magic_fz_discharge_4(缺源)、magic_200008_screen_4(缺源)、eudsty_ro(缺源) / sound/skill-pl-xyfm.wav(缺原音)；9–12阶：magic_fz_discharge_5(缺源)、magic_200008_screen_5(缺源)、eudsty_ro(缺源) / sound/skill-pl-xyfm.wav(缺原音) |
| 修罗 | 阴风惨惨 300053 | 1–1 | 1阶：conjure-xiuluo(缺源) / 原表空 |
| 禅宗 | 金刚护体 400033 | 1–12 | 1–12阶：magic_303(缺源)、beat_303(缺源) / 原表空 |
| 禅宗 | 佛光护体 400039 | 1–1 | 1阶：magic_303(缺源)、beat_303(缺源) / 原表空 |
| 望月 | 含沙射影 500011 | 1–9 | 1–9阶：原表空 / 原表空 |
| 望月 | 先发制人 500021 | 1–12 | 1–12阶：cardshow01(缺源)、magic_400025(缺源)、getmp(缺源) / 原表空 |
| 罗刹 | 战意屏障 400043 | 1–1 | 1阶：原表空 / 原表空 |
| 罗刹 | 探云手 600001 | 1–12 | 1–12阶：原表空 / 原表空 |
| 罗刹 | 鬼影步 600002 | 1–1 | 1阶：原表空 / 原表空 |

## 独立状态源（仅实际已证、已准入术式）
| 术式 | 实际独立原证阶 | 持续原组 | 周期事件原组 |
|---|---|---|---|
| 易筋洗髓 200000 | 1阶 | magic600_2(缺源) | NULL(原表空) |
| 六识神通 200001 | 1阶 | magic601_2(缺源) | NULL(原表空) |
| 天风护体 200007 | 1、2、3、4、5、6、7、8、9、10、11、12阶 | buff_607(缺源) | NULL(原表空) |
| 清风咒 200009 | 1阶 | magic609_2(缺源) | NULL(原表空) |
| 神目如电 200010 | 1阶 | magic610_2(缺源) | NULL(原表空) |
| 云体风身 200011 | 1阶 | magic611_2(缺源) | NULL(原表空) |
| 玉清心诀 200024 | 1、2、3、4、5、6、7、8、9、10、11、12阶 | buff_624(缺源) | magic_200024(缺源) |
| 九天甘露术 200083 | 1、2、3、4、5阶 | buff_624(缺源) | magic_200024(缺源) |
| 血煞咒 300000 | 1阶 | magic500_2(缺源) | NULL(原表空) |
| 化魔咒 300001 | 1阶 | magic501_2(缺源) | NULL(原表空) |
| 迟缓咒 300009 | 1阶 | magic509_2(缺源) | NULL(原表空) |
| 扰心咒 300010 | 1阶 | magic510_2(缺源) | NULL(原表空) |
| 迷魂咒 300011 | 1阶 | magic511_2(缺源) | NULL(原表空) |
| 游魂术 300026 | 1阶 | Magic300526_StatusLast(缺源) | NULL(原表空) |
| 凶兽封灵 300027 | 1阶 | magic_300027_sta(缺源) | NULL(原表空) |
| 凶兽啸天 300028 | 1阶 | magic_300028_sta(缺源) | NULL(原表空) |
| 血毒术 300042 | 1阶 | buff_542(缺源) | NULL(原表空) |
| 嗜血大法 300043 | 1、2、3、4、5、6、7、8、9、10、11、12阶 | magic_300043_sta(缺源) | NULL(原表空) |
| 群魔袭 300072 | 1阶 | eud_skill_sy_2(缺源) | NULL(原表空) |
| 天魔术 300075 | 1阶 | magic_300028_sta(缺源) | NULL(原表空) |
| 锁石术 300076 | 1阶 | NULL(原表空) | NULL(原表空) |
| 虎煞袭 400001 | 1、2、3、4、5、6、7、8、9、10、11、12阶 | buff_542(缺源) | beat_300(缺源) |
| 火雨流星 500006 | 1、2、3、4、5、6、7、8、9、10、11、12阶 | magic_406_ground(缺源) | NULL(原表空) |
| 冰冻陷阱 501224 | 1、2、3、4、5、6、7、8、9阶 | buff504(缺源) | NULL(原表空) |
| 阳炎陷阱 501225 | 1、2、3、4、5、6、7、8、9阶 | magic_406_ground(缺源) | trample_mine1(缺源) |

实际有原C3且无可绘材质：magic_100003_3（原缓存缺材质层 42）；不能拿其它同名近似贴图填补冒称原生。

## 缓存可发现的原技能飞行索引（轨迹尚未恢复）
- 1 → fly_kulou(缺源)
- 2 → charharb_arrow(缺源)

## 原阵面独立依赖（不计 MagicType 施法组）
原整表 144 个源阵面阶，105 个唯一原组：缺源(105)。这里只发现媒体依赖，不声称恢复摆位、生命周期或开放其所有技能。
当前实际准入相关阵面 12 阶，15 组：缺源(15)。
- 100001：1–2阶：lineup2-leaflatent1(缺源)、leafconcealed_persist1(缺源)、leafconcealed_disappear1(缺源) / 原表空；3–4阶：lineup2-leaflatent2(缺源)、leafconcealed_persist2(缺源)、leafconcealed_disappear2(缺源) / 原表空；5–6阶：lineup2-leaflatent3(缺源)、leafconcealed_persist3(缺源)、leafconcealed_disappear3(缺源) / 原表空；7–8阶：lineup2-leaflatent4(缺源)、leafconcealed_persist4(缺源)、leafconcealed_disappear4(缺源) / 原表空；9–12阶：lineup2-leaflatent5(缺源)、leafconcealed_persist5(缺源)、leafconcealed_disappear5(缺源) / 原表空

## 地格陷阱独立原列（实际布置/接触，不冒称原时序）
实际准入并核对 18 阶、8 个唯一非空原组：缺源(8)。原普通MagicType零命中次数的旧命中stub不计主动施法；独立原地格列于真正布置与接触时按已注明的本机映射调用；原持续/周期另列上表。
- 501224：1–3阶：magic_501224(缺源)、magic_501225_1(缺源)、magic_501225_beat(缺源) / 原表空；4–6阶：magic_501224(缺源)、magic_501225_2(缺源)、magic_501225_beat(缺源) / 原表空；7–9阶：magic_501224(缺源)、magic_501225_3(缺源)、magic_501225_beat(缺源) / 原表空
- 501225：1–9阶：magic_501225(缺源)、buff225(缺源)、trample_mine1(缺源) / 原表空

## 三术真实原 I–XII 路线核验（同时列出当前准入最高阶）
| 术式 | 当前合法最高阶 | 原高阶字段 | 原真实资源 |
|---|---|---|---|
| 驭兽术 100007 | 12 | 原 I–XII 逐阶路线完全相同 | shhill_raw(缺源)、shhill_scre(完整)、shhill_all(缺源)、shhill_floor(缺源)、shhill_si(完整) / 原表空 |
| 百影之刃 600007 | 12 | 原 I–XII 逐阶路线完全相同 | 100knife1_conjure(完整)、shadowkill(缺源) / sound/skill-byzr.wav(有原音) |
| 饮血之刃 600003 | 12 | 原 I–XII 逐阶路线完全相同 | bloodknife(完整) / sound/skill-xixue.wav(有原音) |

由真实本机已解包样本/原补充在本地分析，不附原材质、音频、用户存档或网络资源。
