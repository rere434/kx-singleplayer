# 本机建角诊断（不改存档和原资源）

若建角人物模型已能显示、姓名已输入，但门派位置为空，不能仅凭人物3D成功推断门派/原生宠资料完整。点击新档建角界面「复制建角诊断」。文本为JSON，列出实际源文件字节数、文本探测、每门派失败的具体门槛、关联原头像相对路径和DDS解码结果，不含绝对路径、角色名、存档、原表正文、访问凭据；粘贴这一份即可，不用上传完整游戏资源。

若尚未运行新界面，也可进入本仓库目录，在 PowerShell 执行（路径换成本机原游戏完整解包根目录及自己的 Godot4.6 Standard 可执行文件）：

```powershell
& "D:\Godot\Godot_v4.6-stable_win64_console.exe" --headless --path . --script res://tools/role_creation_diagnose.gd -- "--asset-root=D:\开心OL解包"
```

检查程序返回6门派为0退出；少于6为2退出，同时仍输出诊断。无需新建档、加载你的游戏角色或重写原文件。源目录应为包含 `version.dat`、`ini`、`ani`、`data`、`c3` 的上级根，而非任一子文件夹。

| 主要文件 | 现行核对 |
| --- | --- |
| ini/RoleCreateSel.dat | 文本，上限128KiB；原男女形象3/1 |
| ini/RoleCreateEudemonSel.dat | 文本，上限128KiB；门派编号与确切原生物种 |
| ini/UserManualPointConfigScenario.ini | 文本，上限128KiB；Features字段 |
| ini/EudemonType.ini | 文本，上限3MiB；TAB分隔，列索引79/80两个原外观一致 |
| ani/EudemonFace.ani | 文本，上限8MiB；精确Face编号Frame0 |
| 逐门派上表引用的DDS | 相对data/eudemonface目录、精确数字文件名；1MiB/512×512上限，实际解码非空 |

典型诊断：`missing_or_ambiguous`表示缺件、大小写冲突、链接或不能安全读取；`over_limit`表示当前安全上限不够；`binary_or_utf16`表示不符合当前GBK/UTF8文本格式；`*_mismatch`是用户版本可能不同或源表与原种对应不一致；`dds_decode_failed`需要实际检查该原头像文件。不能用随便别的宠物头像、篡改源码映射表或直接删除旧档处理。

原5670参考样本实际6/6，6个文本文件均可读；真实缺目录0/6，每门派均逐项列出问题。现行政策/身份/原生宠及写档门槛未放宽。此新增诊断支持判断具体用户本机情况，不代表其客户端已实测修复。
