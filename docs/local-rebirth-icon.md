# 原兵解人物标志恢复（M82独立视觉补件）

原5670 GUI.ini 确切条目453-3258：人物装备页面原坐标147,282、22×22、type4、Title兵解、AniSection Equip_NewbornPic。原 control.ani 唯一同节 FrameAmount=1、Frame0=data/interface/Equip/NewbornPic.dds；按本机安全大小写路径解析的实物确为原DDS，32×32 RGBA，实际透明裁切包围盒0,0,23,23，文件SHA256 fdc769a8969b1bf7d183d486ee1fe9f8f392371439eaa3d7cb2019b25ba7a3d3。无其它原标志借用。仅当前真实活动兵解临时体在本机恢复页显示该原图标，以原22×22规格呈现；不冒充原被动转世完整窗。没原GUI/ANI或真实DDS就不画，实际源安全路径及图像解码需同时通过。

实际已验证原数据/像素、原22px几何、缺源拒绝，另用实际真实恢复宿主末恢复前的备份临时4级/三真胜只读渲染本机页面，实际带源TextureRect 22px、实际裁切23×23，旧备份无任何写入。该备份SHA256 0e3b6d22aff19ba7f80d0b3b7636c2b56caac100819bb9dd070d57857dbe808e；native_rebirth_icon_guard.gd返回ok和actual_active_page=true。独立仅图标/失败页说明，不改兵解真实账或任何原晋升。原DDS和玩家档不进仓库。
