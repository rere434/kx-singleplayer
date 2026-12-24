#!/usr/bin/env python3
"""Compact local story map receipt. Read-only source/save; no network or rewards."""
import argparse
import hashlib
import json
import os
import re
import stat
import subprocess
import tempfile
from pathlib import Path

import plain_config
import quest_coverage as coverage

ROOT = Path(__file__).resolve().parents[1]
MAPS = ("5topure05-01", "newdesert", "centercity03")
SLOT_CAP = 16 * 1024 * 1024


def regular(path):
    s = path.lstat()
    if plain_config.linkish(s) or not stat.S_ISREG(s.st_mode):
        raise ValueError("文件非普通本机文件（链接／离线文件）")
    return s


def read_slot(path):
    if not re.fullmatch(r"slot-0[1-6]\.json", path.name):
        raise ValueError("请指定单个真实 slot-01.json 至 slot-06.json")
    for p in (path, *path.parents):
        if p.exists() and plain_config.linkish(p.lstat()):
            raise ValueError("档位路径包含链接或重解析点")
    if any(os.path.lexists(str(path) + s) for s in (".next", ".writing")):
        raise ValueError("档位正在写入或恢复中；先退出游戏，不读取该档")
    if not 0 < regular(path).st_size <= SLOT_CAP:
        raise ValueError("档位大小无效")
    with path.open("rb") as f:
        raw = f.read(SLOT_CAP + 1)
    if not 0 < len(raw) <= SLOT_CAP:
        raise ValueError("档位读取不完整或超过上限")
    return raw


def prepare(src, extra):
    # Existing reviewed classification and endpoint parser. Do not emit its full
    # original quest texts or paths. Only the small target subset is passed on.
    audit = coverage.audit(src, extra=extra, focus=list(MAPS))
    out = {}
    for m, row in audit["focused_story_maps"].items():
        points = [{"cell": p["cell"],
                   "uses": sorted({e["quest"] for e in p["requirements"]}, key=int),
                   "domains": sorted({e["domain"] for e in p["requirements"]}, key=int)}
                  for p in row["required_points"]]
        out[m] = {"points": points, "domains": row["mapped_domains"],
                  "quest_ids": row["reviewed_quest_ids"], "sha256": row["sha256"]}
    tasks = {}
    for r in audit["records"]:
        id_ = r["id"]
        if id_ not in coverage.PAID and id_ not in coverage.CONDITIONAL and id_ not in coverage.BEGINNER:
            continue
        if id_ in audit["duplicate_ids"] or r["duplicates"] or r["unparsed_lines"]:
            continue
        ends = []
        for kind in ("start", "end"):
            n = r[kind]
            if n.get("physical") in MAPS and n.get("valid"):
                ends.append({"map": n["physical"], "domain": n["domain"],
                             "npc": n["npc"], "cell": n["cell"],
                             "flag": n["npc_flag_match"], "kind": kind})
        if ends:
            tasks[id_] = {"implementation": r["implementation"], "previous": r["predecessor"],
                          "ends": ends, "gaps": r["gaps"]}
    return out, tasks, audit["source_table_sha256"], len(audit["warnings"])


def run(args):
    src = coverage.Loose(args.asset_root)
    extra = coverage.Loose(args.map_supplement) if args.map_supplement else None
    output = args.out.absolute()
    if output.exists() or os.path.lexists(output):
        raise ValueError("报告目标已存在；请选择新文件名，不会覆盖")
    # Never write into the asset tree (including its optional supplement) or
    # selected role directory. Resolve existing parent separately before opening.
    parent = output.parent.resolve(strict=True)
    for base in (src.root, extra.root if extra else None,
                 args.slot.absolute().parent.resolve(strict=True) if args.slot else None):
        if base and (parent == base or parent.is_relative_to(base)):
            raise ValueError("报告须保存到资源根／角色存档目录之外")
    output = parent / output.name
    if output.suffix.casefold() != ".json":
        raise ValueError("报告文件需为 .json")
    if args.quest and not args.slot:
        raise ValueError("--walk-quest 必须同时指定 --slot")
    saved = read_slot(args.slot.absolute()) if args.slot else None
    godot = args.godot.resolve(strict=True)
    version = subprocess.run([str(godot), "--version"], capture_output=True,
                             timeout=20, check=True).stdout.decode("ascii", "replace").strip()
    if not re.match(r"^4\.6(?:\.|$)", version):
        raise ValueError("请选 Godot 4.6 Standard／console 可执行程序")
    maps, tasks, stamps, warnings = prepare(src, extra)
    if args.quest and args.quest not in tasks:
        raise ValueError("指定任务不属于当前唯一已核源三图任务候选")
    with tempfile.TemporaryDirectory(prefix="kx-story-ready-") as td:
        temp = Path(td)
        req = temp / "request.json"
        req.write_text(json.dumps({"maps": maps, "tasks": tasks, "quest": args.quest or ""}), encoding="utf-8")
        slot = temp / "selected-slot.json"
        if saved is not None:
            slot.write_bytes(saved)
        env = dict(os.environ)
        for key, name in (("HOME", "home"), ("USERPROFILE", "home"),
                          ("XDG_DATA_HOME", "data"), ("XDG_CACHE_HOME", "cache"),
                          ("XDG_CONFIG_HOME", "config"), ("APPDATA", "appdata"),
                          ("LOCALAPPDATA", "localappdata")):
            p = temp / name
            p.mkdir(exist_ok=True)
            env[key] = str(p)
        cmd = [str(godot), "--headless", "--audio-driver", "Dummy", "--path", str(ROOT),
               "-s", "res://tools/story_readiness.gd", "--", "--source=" + str(src.root),
               "--supplement=" + (str(extra.root) if extra else ""), "--request=" + str(req),
               "--sandbox=" + str(temp), "--slot=" + (str(slot) if saved is not None else "")]
        r = subprocess.run(cmd, capture_output=True, env=env, timeout=600, check=False)
        lines = [s.removeprefix("STORY_READINESS ") for s in r.stdout.decode("utf-8", "replace").splitlines()
                 if s.startswith("STORY_READINESS ")]
        if r.returncode or len(lines) != 1 or b"SCRIPT ERROR:" in r.stderr:
            raise RuntimeError("Godot 原图探测未完成（退出码 %d）；没有成功回执。请确认已导入仓库工程。" % r.returncode)
        result = json.loads(lines[0])
    # Use fresh directory resolver to catch a replaced/ambiguous source during
    # the probe. Do not report stale terrain or role success on a changed input.
    fresh = coverage.Loose(src.root)
    for rel, digest in stamps.items():
        p = fresh.locate(rel)
        if not p or coverage.file_sha(p) != digest:
            raise RuntimeError("原数据表在核验中变化；请停止修改资源后另跑")
    if args.slot and read_slot(args.slot.absolute()) != saved:
        raise RuntimeError("选定档位在核验中被其他实例改动；不输出成功报告")
    result.update(schema="kx.local-story-readiness/1", read_only=True, engine_version=version,
                  source_table_sha256=stamps, source_warning_count=warnings,
                  slot_bytes_unchanged=True if args.slot else None,
                  local_rule_scope="repository_defaults_in_isolated_user_dir",
                  no_gameplay_settlement=True, no_user_save_write=True,
                  caveat="仅原地表/源点和隔离实际角色步行回执；不发奖励、不确认任务可领取、不代替原门、Windows画面验收或完整地图摆件。")
    raw = (json.dumps(result, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8")
    # This private narrow report deliberately excludes raw slot bytes, name,
    # digest of the slot, absolute paths and original dialogues.
    for secret in (str(src.root), str(extra.root) if extra else "", str(args.slot.absolute()) if args.slot else ""):
        if secret and (secret.encode("utf-8") in raw or secret.replace("\\", "/").encode("utf-8") in raw):
            raise RuntimeError("报告包含本机绝对路径；已拒绝写入")
    if len(raw) > 64 * 1024:
        raise RuntimeError("报告异常过大；不写全量数据")
    with output.open("xb") as f:
        f.write(raw)
    print("剧情资源实查：%d/3地图地表通过；古洞→2080本机路线：%s；城区双段：%s；角色步行：%s" %
          (sum(x["terrain"] == "ready" for x in result["maps"].values()),
           result["local_story_link"]["status"], result["local_city_link"]["status"], result["role_walk"]["status"]))
    print("新建小报告：%s（%d B）" % (output.name, len(raw)))
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--asset-root", type=Path, required=True)
    p.add_argument("--map-supplement", type=Path)
    p.add_argument("--godot", type=Path, required=True, help="Godot 4.6 console executable")
    p.add_argument("--out", type=Path, required=True, help="new small JSON path; outside source/save")
    p.add_argument("--slot", type=Path, help="optional exact selected existing slot-0N.json; close game first")
    p.add_argument("--walk-quest", dest="quest", help="optional one reviewed quest with point in saved current map")
    try:
        return run(p.parse_args(argv))
    except (ValueError, OSError, RuntimeError, subprocess.SubprocessError) as e:
        print("未完成核验：%s" % e)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
