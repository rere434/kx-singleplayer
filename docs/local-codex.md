# 离线幻兽宝典

用自己的 XLSX 或 CSV 合集导入，只写本机，仓库不携带宝典数据。Python 3.10+ 自带库即可。不运行 Excel、公式、宏或附件程序。源内的网址都是资料字段，不会访问。

## Windows 命令

    py tools/import_codex.py --source "D:\资料\开心幻兽宝典.xlsx"
    py tools/import_codex.py --source "D:\资料\开心幻兽宝典.xlsx" --source "D:\资料\开心幻兽宝典_可筛选CSV合集.zip" --local-root "D:\KXClient"

也可指定目录，仅选择该目录名称含“幻兽宝典”的 XLSX/ZIP，忽略 Excel 临时文件；有多个同类版本时必须选具体文件。默认输出 user://kx_codex（Windows 为 %APPDATA%\KXOfflineRPG\kx_codex），--output DIR 可替换为工程外的本机目录。不要发布缓存、JSONL 或输入工作簿。

成功返回码0（标准输出 JSON），失败非0。新快照须完成并通过索引复读，才原子替换 catalog.json；原快照不删除，中断不能让旧索引访问半张表。拒绝重复主键、缺必要表/关键字段、越界或重名 ZIP 项、宏、嵌入对象、DTD/实体声明，ZIP ≤256项、每项≤24 MiB、总量≤64 MiB。

## 数据合同

* catalog.json：schema=kx.codex/1；pet_count、pets、source（输入文件名/类型/SHA256）、tables（当前快照相对路径）、local、conflict_count、conflicts_file。每个条目有整数 pid、名称/类别/属性及内丹类型、地图、星级技能记录数、可选形态数及 model_id 等。不用绑定游戏模型也能查询。
* initial 的 hp/mp/attack/defense/agility/luck 各有 min、max，只描述初始范围，**不是成长率或成体数值**。空值保留为 null，合法 0 不改写。星级技能记录数按星级重复累计，不等于独立技能种类。
* 11个数据表独立 JSONL，原字段在 values、对应输入物理行号在 rows。filled_by 标明由次来源补空的字段。工作簿额外的检索导航只按排版资料保存。地图无记录即无可证分布，不填写默认地图。
* 同义字段优先：宝典 XLSX → 同版宝典 CSV → 有明确 PID 且定义相同的客户端补充表。非空冲突值及只出现于一份输入的行写入清单；“初始属性上下限”优先于总表范围字串。次来源仅能补缺，不能改写 0。
* 官网 PID、本地幻兽类型、模型目录、技能索引是不同命名空间，**不靠同号、同名、头像/GIF尾号或行序自动绑定**。没有确认链接不表示资源缺失。
* 若本地另有明确映射证据，可用 --bridge FILE 指定 UTF-8 TSV；或置于外部根 ini/sdb_tsv/PetCodexBridge.tsv 并传 --local-root。必须含 official_codex_pid、source_ref（具体证明该关系的原记录/字段）；可选 model_id、name、category、attribute_category、core_category、initial_hp_min / initial_hp_max 等同语义字段。无明确来源不要猜测生成此表。

回归：py tests/codex/test_import.py。测试仅在临时目录用原创合成小表。真实输入单XLSX、单ZIP、双源均得到相同124个宠物摘要；11表合计15002行，双源零冲突，当前本地根无明确PID桥。这不代表原游全部版本，更不等于其中每个模型/技能已实装。

### 离线宝典页与客户端捕捉图鉴不同
对照[官网目录](https://kx.99.com/guide/petbd/mulu.shtml)和[单个幻兽详情](https://kx.99.com/guide/petbd/pet.shtml?pid=113)，离线页支持搜索、类别／地图／官职三个选择器（可筛官方未列者），按星级查看本机导出的技能节点，并清楚显示形态数量、初始区间、内丹与飞升神技是否收录。技能来自同一导入快照的星级速查伴随表；不读取表中链接，也不将官网所列技能计为本机已学习。数据缺失不会根据模型号、形态数或附近条目猜测。界面是离线查询辅助，不自称游戏内捕捉图鉴。


### 先做实际属性候选对账（不自动绑定）

先通过本机导入器生成宝典索引，然后运行：

    py tools/audit_pet_candidates.py --asset-root "D:/KXClient" --catalog "%APPDATA%/KXOfflineRPG/kx_codex/catalog.json"

加 `--details` 输出每只幻兽的同名候选、不同的已知端点、原外观候选、全零占位提示和源行指纹。整个命令仅本机读取、标准输出JSON；不会联网、写源表、生成桥或者改存档。成功返回0只是对账成功，尚未确认身份仍属于候选。只读已核语义的5670表，不把不同版本/未知单位当同一套数据。保留宝典空值和0的区别、排除重复物种ID，数字单元的首尾ASCII空格不构成新属性。

此批实际原件对照：124只宝典中122只有同名候选，其中104只有一条同名且六维12个端点全同的客户端物种行（含同名全零怪物被排除的情形），18只无同名完整相等行，2只无同名行。900条合法客户端初始范围，不含坏行；其中一条实际数字带前置空格，已修正有效范围读取并保留原字节指纹。**104是候选，不是官方PID外键**；同名同范围也可能是不同身份，尚未证实的差异不自动覆盖。用户提供独立的物种关系证据后，仍由上面的明确桥接机制使同义初始范围以宝典为准。

`python -B tests/codex/test_audit_candidates.py` 使用原创夹具验证缺值、同名占位、两条全同候选、重号、未知版本及只读行为。

### 独立复核桥（明确选择，默认关闭）

现阶段仅支持魔灯：官网 PID 15 与本机5670类型100700的多源复核。原工坊配方明确指向蛋10100700，购蛋表与物品表为魔灯蛋，原怪物10032使用100700，原Face442蓝灯鱼头像与官网[魔灯](https://kx.99.com/guide/petbd/pet.shtml?pid=15)头像同类；同名424100的六项全为0，是其它原NPC名称使用的占位行，不采用。这些是身份复核证据，**不是官网给出PID→类型号的外键**。其它候选，包括筋斗云，保持只读。

    py tools/import_codex.py --source "D:/资料/开心幻兽宝典.xlsx" --local-root "D:/KXClient" --preview-reviewed
    py tools/import_codex.py --source "D:/资料/开心幻兽宝典.xlsx" --local-root "D:/KXClient" --reviewed-bridges

预览输出 JSON 证据和差异，不写目录或索引。只有后一条明确选择才写新的本机索引，不与手工明确桥混用；亦可在 Prepare-Local 正式导入时加 --codex 与 --reviewed-bridges。八份原文件、原物种行、独立实看头像指纹均记录，运行时还须与选中资源根一一验证；版本、原关系或范围改变则拒绝使用此复核。仅同义初始六项，敏捷2～112→1～77，其余五项全同，不改成长率、战斗机制、模型或其它123只宝典数据。空项、全零占位不自动填补。

不写原客户端文件，也不改旧存档或重抽个体。启用后仍可检验原范围下已有同种个体、原范围内互相幻化；不允许新旧来源混算。之后若不带此参数重新导入，则以原物种新生；已经按复核范围出生的个体保留原始记录，须恢复同一复核索引才可再次执行六维幻化/来源校验。请保留自己的本机快照。未联网、未获得原服真实个体随机分布。

真实样本验收：`python -B tests/codex/test_reviewed_bridge.py --asset-root ROOT --source XLSX`。使用独立临时数据目录执行Godot `--headless --path . --script res://tests/reviewed_pet_birth.gd -- --asset-root=ROOT --plain=原始索引绝对路径 --reviewed=复核索引绝对路径` 可复核20项：900条客户端原行、唯一复核连接、旧敏捷110个体仍可查/同源幻化、安全拒绝混算、其它899条字典不变、变更源指纹和未复核区间时拒绝。测试用一次性Godot用户目录；不会打开或修改用户正式档。
