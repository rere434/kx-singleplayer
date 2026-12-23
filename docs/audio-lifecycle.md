# 战斗音频的退场与快速重入（Godot 4.6）

旧实现退场时只显式停止背景声、短音等场景消失。Linux Dummy 驱动在实际演武直接退到资源台随后立即退出，18项玩法检查正常，但 verbose 报告仍引用 `AudioStreamPlaybackWAV` 和 `AudioStreamWAV`，并非战斗角色节点本身泄漏。固定等 0.4 秒能令报告消失，却不能验明谁持有声音。

现在每个场景只清理自己的声音。退场先封闭新的发声请求，然后断开依赖自身的循环/播放完回调，逐一 stop、清空播放器的 stream、释放短音、BGM及本场缓存；清理可重复调用。效果时间队列也清空，晚到的本场指令不能重新启动音效。下一场可在同一帧开始，不等待上一场混音结束、不静音全局音频总线。

**「停止的节点」与「混音线程已放下最后一个资源引用」不同**。[Godot 4.6 的 AudioServer 源码](https://github.com/godotengine/godot/blob/4.6-stable/servers/audio/audio_server.cpp#L1187-L1217)对普通流将停止请求标为淡出后删除，并非同步完成。因此不承诺停止调用返回的同一微秒就释放所有引擎引用。诊断仅在测试中启用弱引用：场景退到资源台后逐帧确认它实际回收，若仍存在超过上限则测试失败，无固定等待，也不会延慢游戏退场。

三条验证：
1. `tests/native_discovery.sh --host --asset-root=/absolute/source`：真两敌原模型、21个宿主断言（含原18个），追踪实际演武的播放对象和缓存资源；直接返回不改真实存档。
2. `godot --headless --audio-driver Dummy --path . -s tests/fx/audio_lifecycle.gd -- /absolute/source`：同帧并发19次原WAV与1首OGG，最多12个短音玩家。退场后不等即重入，旧弱引用全部消失，二场PCM仍非零，二次隐式退场正常。没有修改原素材。
3. `godot --headless --audio-driver Dummy --path . -s tests/fx/smoke.gd -- /absolute/source /absolute/fx-cache`：两招真实技能音效的混音采样独立验证。在模拟声卡录到波形不代表 Win11 真扬声器试听。
