# Windows 离线包

## 在自己的电脑上玩

1. 把完整 ZIP 解压到同一个新目录，保留 **KXOffline.exe** 与 **KXOffline.pck** 紧挨着，不要只带 EXE。试玩包是 Godot 4.6 Standard 的 Windows x64 导出，不需要另外安装 Godot、Python 或原游戏启动器。
2. 双击 **KXOffline.exe**，点 **选择资源目录…**，指向你已有、授权使用的**普通已导出资源**根目录，里面能看见 `ani`、`c3`、`map`、`data`、`ini` 等。不是选 exe 的目录、压缩包或原版登录器。包里没有原游戏资源；只有私有归档而没有已导出的普通资源时，此包不能直接把它们变成已导出的素材。
3. 读到目录版本和文件数后进入地图。若有单独的原地图图块补充根，用 **选择地图补充目录…**；可省略，缺少的必要资源应有诊断而非冒充原图。换盘后重新选目录，不要修改原素材或向它覆盖文件。
4. 本机验收建议：断开网络并关闭原游戏登录器；从启动器进入地图，检查角色/幻兽与场景，移动、开战、手动用技能并听音效，有内容可存后退出再启动。只有在自己 Win11 的屏幕、输入、音频和实际完整目录验证后，才算本机实机通过。

**可选：准备特效或导入幻兽宝典。** 包内有 `Prepare-Local.cmd` 与 `tools/`，首次在自己的普通资源上生成特效缓存时需 Python 3.10+、NumPy 和 Pillow；本包不会联网安装依赖。若只导入自己的宝典 XLSX/CSV 合集，用 Python 3.10+ 标准库即可，执行：

```powershell
py -3 tools/import_codex.py --source "D:\资料\开心幻兽宝典.xlsx"
```

完成后在主页点 **幻兽宝典**。程序和脚本随包，用户的工作簿、原资源、生成的贴图和宝典缓存都不随包。参数和各自的使用范围见 [本机准备](docs/local-setup.md)、[宝典导入](docs/local-codex.md) 和 [技能特效](fx/README.md)。单纯启动游戏、读取已有缓存无需 Python。

也可以从 PowerShell 指定已导出资源路径（路径有空格、中文时保留引号）：

```powershell
.\KXOffline.exe -- "--asset-root=E:\开心 OL\游戏资源" "--supplement-root=D:\地图图块补充"
```

程序没有代码签名。需要核对来源时，对照同包的 `export-manifest.json` 查看 SHA-256，不需要关闭系统安全功能。`export-manifest.json` 是构建证据，不是启动依赖。资源、规则与试玩范围见源工程说明；有文件不代表原版玩法、网络服务或存档已经复原。

## 开发者复现

引擎和模板须同为 4.6-stable **Standard**，不是 .NET 模板。下载 [Godot 官方 4.6 发布](https://github.com/godotengine/godot/releases/tag/4.6-stable) 的 `Godot_v4.6-stable_export_templates.tpz`，可通过 Godot 的管理导出模板安装。正式 Windows x64 平台和模板对应 `templates/windows_release_x86_64.exe`；同版控制台包装器是 `templates/windows_release_x86_64_console.exe`。导出使用标准 [Windows Desktop](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_windows.html) 预设，PCK 不内嵌。

普通命令：
```sh
godot --headless --path . --import
godot --headless --path . --export-release "Windows Desktop" /existing/output/KXOffline.exe
```

包括 PCK 内默认表和脚本实际加载的复验（仅 Python 开发工具，非玩家必需）：

```sh
python tests/packaging/build_windows.py --godot /path/to/godot-4.6 --work /tmp/kx-export-work --out /path/to/dist
```

可选 `--xdg-data` 用隔离的 Linux 数据根（其中有 `godot/export_templates/4.6.stable/`）。该脚本只快照明确列入白名单的项目源目录，不发布用户外部素材、开发机目录或测试夹具。验证除了 AMD64 PE 头以外，还用真正 Godot 4.6 挂载发出的 PCK，解析全部在白名单中的 JSON、加载场景/脚本/规则资源。Linux 的打包和 PCK 读取均不等于 Windows EXE 已实际运行。

引擎与第三方组件许可见 [Godot License](https://godotengine.org/license/)。
