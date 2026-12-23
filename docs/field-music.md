# 本地图乐区

进入真实地图后，游戏对照本机 `ini/GameMap.dat` 的逻辑地图和 `ini/MusicRegion.ini` 的矩形格区，仅播放表中写明且本机确有的 `music/*.ogg`。不用同名近似、相邻编号、其他场景音轨冒充。没有选逻辑图时，只有对应的各逻辑图对这个格点给出一致曲目和间隔才播放；多条区域给出相冲突的播放清单时保持安静。

在目前样本里读到 **352条可解析区域**。两个都叫 `MusicRegion031` 的段是不同逻辑图：段标题不是标识。四张已能探索的地图中，演武场 `hou-pk01` 的七个域都选中原曲 `BGM-Battle-Boss.ogg`，实际在场景播放，从声音总线采得非零输出并验了切图停止、释放。竹林202没有原乐区；南门100指定 Title-southgate，不能把现有的 Area-southgate 当作它；古洞指定草原02，手头只有01。后两者本机若补入精确文件，重新入图就可用。不能把「表中有曲」等同于「已听到」。

同一乐区进入时先尝试其有文件的开场曲，随后循环表中有文件的正文曲；两曲间等待按 `DelayTime` 的本地秒数解释。没有恢复原端短区域的优先级以及 `TitleMusicTime/MusicTime` 时钟同步。设置槽为 `user://field_music.local.json`，可设 `{"enabled":true,"gain_db":-20}`（-60至0dB），无效字段/数值停播，不改原表。战斗音乐和动作音效继续由战斗场景管理。地图界面参照[原寻路窗](https://kx.99.com/guide/feature/pathfinding_test.shtml)，历史截图不证明曲目或音量。

测试：`GODOT=/path/to/godot sh tests/field_music.sh /absolute/local/expanded-client`。Linux Godot真实文件及混音，非Windows扬声器听测。
