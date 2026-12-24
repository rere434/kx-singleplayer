# M60烈风与种族被动原媒体预检

原5670样本逐条读取两种种族被动(200041/300053)及烈风蚀骨300054各12阶，共36原行。123/123项源和受控负例，非已学角色实际高阶战斗。

200041原所有阶有lineupchange的intone废置原组与独立TSkill-magic.wav，当前真实原组和WAV都存在；原字段即便都标有主动阶段，也不得把已确认被动变成主动。300053原intone为conjure-xiuluo五变体，无原声，同样必须不播放。两种各12个显式伪造cast负例进入真实普通Arena，均不产生原图、音或额外队列。未生成被动实际战斗。

烈风全部12阶有本人动作611、受击320、一次原命中；I/II原attack delay1000ms、hit interval500ms，III–XII delay3000ms、interval4000ms，仍只有单次命中，绝非重复Hit。真实原位置为施法magic_300054五变体、地面magic_300054_hit/2/3/4/5五变体、目标固定magic_300042_beat，共11唯一原组；实际专用原声skill-xl-lfsg.wav。当前样本这11组和原音均缺，不用另一咒替，实际原直播放器每级只在准确延迟发送一次hit cue，无绘制/声音。I–IX实际原SkillStatus有行但持续/周期都NULL；X–XII无对应status row，绝不造。用户全量素材时同一精确源缓存入口可验证真实组。

    godot --headless --audio-driver Dummy --path . --script res://tests/fx/gale_passives_source.gd -- <实际源根> <实际已准备的原FX缓存>

本页仅证原媒体定义、受控不播和准确时点，后续必须用真实已付端阶档证明实际伤害及演出。
