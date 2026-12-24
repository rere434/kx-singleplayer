# 原组合演出源 3DEffectList.ini（本机导入）

实际5670资源表独立19个父定义，44个有序子项、43个唯一子组（seal_accept两父共用）。原父**不是**独立C3源目录，不能将父名误列为本机缺一个C3后便丢整组。实际目标文件树：43子名均有目标条目，173个C3、142个DDS；其中5个名目标仅DDS无C3：beast_expedition_2、beast_expedition_3、facesign02、surf_water02、surf_water03。这是目标源文件索引，不是本机原材质已得。云当前原包加补充43子原C3源全部缺，0真正组合像素恢复，缺者不会借原通用组或生成伪动画；DDS-only也不被当作可动画的C3。

## 原始结构与可恢复路径

实际表 `ini/3deffectlist.ini` SHA256 e8fe4728bce6e70d631dadda78897f61b04a45f4258488fb706d7e19b1db8d0d。原语法 `[group]\nAmount=N\nchild delay_ms`，逐行保序、延时毫秒；本机兼容安全明文覆盖层 ini_明文。19个父：
- waistwater、overwhelm、backtrack、attack_screen、god_powerskyleft、god_pppppleft；
- beast_expedition_1a..9a；
- magicpet_corsair_cb、magicpet_qcyc_cb、sealsucces、seallost。
需要按现有 `Prepare-Local` 正常准备全表；明确仅当前已准入时，按原实际技能相依父组展开；`python tools/fx_prepare.py --root <本机已解包根> --cache <独立本机目录> --skills 500052` 可单独核暗影噬魂。所有父定义均记录，完整全表模式准备19组全部真实子；每个真实子只进一次现有按源内容签名缓存，不复制原素材入仓。配方表哈希进入准备输入签名，原定义改变/材质变化必须重新准备。原组合父/同名C3冲突、路径歧义、循环、重复子、无效数量/超界延时、缺原C3、DDS-only明确阻断；可审计原子仍独立准备。用本机源原路径及原C3/DDS哈希、子图集SHA、实际原定义SHA严格校验；补件目录的候选单列，无游戏运行时持有该根的授权绑定就不自动播放。真正源缺时只报缺，不无限等。实际用户本机外部资源更新后重新运行Prepare。原图集不上传、不用原图集当可制造角色。

## 当前已准入回场演出

真实MagicType有7个组合父、75个直接引用（另一些父在原表的别系统），当前已准入仅暗影噬魂500052 I–XII的backtrack共12阶，真实 strBackEffect，原bHasBack=1、uBackAction752回场及原caster锚；实际原三拍2.0/3.8/5.6s，保持原独立动作计时。backtrack原5孩子依次surf_fish01、surf_fish02、surf_water01、surf_water02、surf_water03，原延时全0。前3目标1C3+1DDS/组，后2各DDS-only。云现有实际Prepare指定500052只取得5个原子缺项，其余原直接组也缺，0实际像素，不会猜图。运行时只按确切源本阶已存在的回场 phase+caster 绑定，这些孩子同原父锚各用实际烧出的自身图集原锚，相对原源时刻开始。无新增sound/action/hit/HP、不借别的原技能、离位或切换回合即清理延迟子、不把源表其他6个未准技能或非技能组提前播放。正式源位置仍为当前玩法已核本机caster胸前锚，与原客户端屏幕坐标/子组精确相对投影未作实际原客户端视觉对照。

## 验证

1. Python `tests/fx/test_native_effect_lists.py` 五项（含15个坏源实例）通过；实际5670原19定义/44项/43子全部解析。上述单招实际Prepare生成19个所需组记录，1父+18缺子或其它组，0假像素；记录的backtrack5子均0ms，实际源缺。
2. `python -B tests/fx/composite_effect_fixture.py --root <实际原根> --actual-cache <上述真实单招缓存> --godot <Godot4.6路径> --prepare-project <包含prepare新源的工程>` 67/67：12各阶真实原读表/返回cue缺原母+子报告、非准入不播放；另明确自制3帧C3/PTCL及DDS小控制夹（不是真原素材）通过相同准备和运行时读取，两个确切原格式子一即时、一400ms后播放，DDS-only第三不播；实际gate缩速、源回场唯一cue、相同caster锚、退场/下一回合清理、改变源C3或atlas或原定义均拒绝过期。此测试不是实际原组合图或耳听、未重复真实游戏。
