# 场外动作快捷位
在正式地图点击表情入口旁的快捷按钮，选 F1–F8、选当前模型确实能播的原动作、点绑定即保存；单格清除同样一次。选择与悬停不写档；全部重置保留一次确认，本机交互设置也可恢复普通单格确认。快捷位随正式角色保存，原菜单的鼠标入口保留。无绑定仍按单机既有默认键操作；同槽不能抢战斗、文本输入或修饰键。蜀山 F8 不允许分配人物动作，另见[原剑场外飞行](native-sword-flight.md)；官网也记载可以设置遛宠、技能；首批只接已核实的人物动作；后续已接[实际个体的遛宠键](individual-stroll-shortcut.md)，战斗法术见[已学法术快捷位](learned-skill-shortcuts.md)。切体型、持械或换资源后不满足当前动作时，显示原因，不偷偷改为另一条动作或打开另一项菜单。
- 官方[人物界面和快捷栏](https://kx.99.com/guide/intro/character_info.shtml)说明 F1–F8 用于动作、遛宠、技能，蜀山 F8 为御剑飞行。[原快捷图标小图](https://img6.99.com/kx/images/guide/intro/jmcz/kjj.jpg)只展示一个槽，不是整个设置窗。[聊天画面](https://img6.99.com/kx/images/guide/feature/chat/ltxt_01_1.jpg)用于核对底栏位置。
- 客户端 Control.Ani 的 Main_ShortcutBtn 四态、chat_F1Pic 至 chat_F8Pic 逐项绑定各自 DDS，实际动作按 Act.ini 及当前骨骼。未取得原设定窗全图，选择/显式整栏重置确认是本机适配。缺 DDS 显文字，缺动作不替换。

回归：`tests/field_action_keys_host.sh --asset-root=本机原目录 --supplement-root=竹境目录`。追加 `--shushan` 用新建蜀山男角色验证 F8 和两个过期确认；`tests/field_action_keys_cold.sh <已绑定F2招呼的正式测试档> --asset-root=... --supplement-root=...` 将存档复制到新的临时 HOME，再由独立 Godot 进程验证按键及不写档。原档不动。这些是引擎与真实资产测试，不等同 Windows 键盘或显卡验收。
