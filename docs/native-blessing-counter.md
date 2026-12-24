# 通宝仙：每日祝福双倍入口

有尚未过期的真实星／月／神祝福时，在仙隐城正式域1000走到**306,260**按F，选「领取祝福双倍」，核对后确认。玩家若没祝福会看到原因。该柜只办理领取，不卖祝福，不接任务；不会自动写盘，不与旧经验窗口或大小双倍药叠加。

5670 `NpcID.dat` 1693「通宝仙」，`MapFlagNPC.ini` 的图标在303,260，`MapDestination.ini` 「神祝双倍经验」明确给306,260，以及有效祝福每天免费一小时。图标位置不是办理点；不借别的NPC任务条目或立绘。[官网仙隐城旧版NPC一览](https://kx.99.com/iframe/all_npc.shtml)也列赐福圣使，但旧页坐标271,80不同。未找到经验证的专用领用窗整图；领取页为本机操作，不称原窗1:1还原。视觉来源及原状态图标参见[已有祝福证据](blessing-experience.md)。

柜台复用原M49 `blessing_experience.grant`、同一真实会员和日账：默认3600秒、本机UTC日一次、原资格签名和药水互斥；与普通经验入口共用，不重发任何材料或钱。柜台打开时和实际提交时都核对地图原表/可走格、原域与在场，换图或同皮9000/市场采购访客不能领。原源不足时锁柜。

云样本没有仙隐城原地表。`tests/blessing_counter_source_guard.gd` 用真实原表，不依据坐标相似猜合。`tests/blessing_counter_split.gd` 两份真实人物完全分离：在作者城地表以已存城域的人物走到导航点按F，只验证无祝福被拒；另一位已实际支付使用星祝福的人物保持原竹境档不写，仅在相同控件以独立内存CAS验证领取与防重。此项**不是**同一会员真实经地图门到城后实际领取。

### Same real character, complete paid route (supersedes the earlier split-only acceptance)

The same genuine six-win level-72 Star Blessing holder started on the real bamboo map, with 432 silver, no return scroll and no daily double. In the full Godot game they bought native item 2010014 at the existing local shop conversion for **10 silver**, used it from the bag to enter the genuine destination map ID **1000**, and walked on the safe, connected *authored test city terrain* to (306,260). At the original NPC's counter, cancel wrote nothing; confirming awarded the same M49 ledger entry, exactly **3600 seconds**. The common claim path then refused a second claim. End: 422 silver, no roll, unchanged membership source and no additional spirit spend, no fabricated city position or eligibility. The cloud still does not have original city terrain or art.

Native source 16/16; independent split/negative checks 14/14; complete game UI 18/18; independent cold reads 7/7. First startup had stopped before purchase at a test-only JSON numeric comparison; only that assertion changed. Same disposable copy continued, no rebuy/regrant. The original earned owner save was untouched. For private fixtures: `python3 tests/blessing_counter_scroll_host.py --assets ASSETS --fixture AUTHORED_CITY_WITH_BAMBOO --supplement MAP_SUPPLEMENT --earned-slot EXISTING_SIX_WIN_OWNER --godot GODOT`. For read-only cold comparison add `--cold --resume EXISTING_DISPOSABLE_RUN`.
