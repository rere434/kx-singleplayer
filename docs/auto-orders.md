# 自动指令（M46）

原参考：2009年8月3日的[自动练功指南](https://games.sina.com.cn/o/z/kx/2009-08-03/1703343667.shtml)，实见该页的[自动按钮](https://i0.sinaimg.cn/gm/cr/2009/0803/2946297093.jpg)。5670本机样本的 `ani/Control.Ani [Fight_AutoAttackBG]` 明确指向 `data/interface/Fight/AutoAttackSetupBG.dds`，实际透明裁边193×458，图内已有「人物指令」「幻兽指令」、捕捉/攻击方式的底板、未写文字的单选点；同时已有 `Fight_AmendBtn`。这就是界面渲染使用的真正原皮。原捕捉及攻击各选项的具体实现尚未有充分原证，本机四种指令及右侧个体/技能选择区为单机实现，不称原选项逐字还原。

- 实际正式斗法（非练习庭）右下指令区「修改」，也可 Alt+Z；打开后暂停自动，确认只更新本次运行、同一角色/档位/资源的当前真实个体指令。新建档清除旧指令，取消不改原设置。
- 可逐一为上场人物/幻兽选既有灵活AI、普通攻击、已学合法技能、防御；技能必须该个体实际持有，原有目标/法力校验保持。失效先尝试普攻，仍不可用才防御。没有猜测原技能、借其他角色技能、自动捕捉或自动吃药。
- 自定义指令自动推进到25完整轮后交还人工，来源为历史指南；旧默认灵活AI和既有自动巡猎没有强行改为同一新限制。本机 `rules/auto_orders.json` 默认开、25轮；`user://auto_orders.local.json` 可覆盖 enabled（布尔）与 round_limit（1–100整数），非法关闭该自定义入口。参数工作台提供同一校验。本会话指令不写旧正式存档；不承诺冷重启保持。
- 真实 Linux Godot 宿主隔离新档：先实际胜一场赚银、实际学罗刹600008，原设定底板与技能选择可操作；确认和取消前后正式文件逐字节一致；真实自动动作施放该术确实扣MP；受控0MP副本按真实合法普攻回退；独立配置1轮时真实自动退出并继续战斗，放弃不结算，下一战同个体记得该指令。13/13。未测实体Win11输入。

## P2 detail/usable confirmation

The existing original automatic attack background is unchanged, including its 193×458 cropped original source. The selected actual actor and already-listed source skill now expose the same cached dark detail card as the manual spell selection UI. The native popup items provide the same plain-text data: actual body and current HP/MP/GP (at configuration time), actual in-roster pet reference/UID if present, source grade/cost/target type if listed. These are not promises of availability at a future turn, and source passive/field-only markers are not new active AI behavior. Optional original ANI/DDS icons use the exact ID section. Selecting only changes the draft, and the original single explicit Confirm applies the runtime preference; Cancel retains the old preference. No new AI, auto medicine, target, capture grant or save action. On subsequent actual actions the same Orders.selected dynamic eligibility/MP/target fallback still runs.

A headless embedded-window measurement of the actual **prior** controller (18bd418) at 1280×800 with one controlled capture entry exposed a 498×3845 dialog with its actual confirmation control at y3805, outside the usable viewport. The old wrapping settings labels were allowed to force the whole dialog's height. This checkpoint keeps the original left panel fixed and gives the independent right settings section a bounded-width, vertical scroll container. Long descriptions and capture entries no longer push Confirm/Cancel off the viewport. The actual source/controlled dialog guard tests/auto_order_detail_guard.gd reads real grade XII + original icon and actual original background and exercises real embedded Viewport mouse input, distinct same-name pet identities, draft isolation, cancellation, confirmation, and original dynamic MP fallback. The test uses controlled actor rows, not an existing player's game; no full-host or native Win11 screenshot is claimed.

Measured final 890×570 embedded viewport: 513×516 dialog, actual confirm center (530,528), 551px available scroll range for 12 controlled options; one actual mouse confirmation emitted each existing preference signal once. Final source/controller guard 22/22.
