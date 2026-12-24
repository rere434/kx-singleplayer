"""Discover raw original SkillStatus media for private full-table cache work.

A raw state/add/event reference is not a runtime phase, a learned skill, a
lifetime policy, a card, or permission to play. The separately reviewed
statusDependencies runtime source contracts must remain unchanged.
"""
from __future__ import annotations
import argparse
import collections
import csv
import hashlib
import io
import json
import re
from pathlib import Path

from fx_group_cache import canonical, filehash
from plain_config import choose

SCHEMA = "kx.raw-skill-status-candidates/1"
LOGICAL = "ini/sdb_tsv/SkillStatus.tsv"
MAX_BYTES = 8 * 1024 * 1024
MAX_ROWS = 100_000
FIELDS = ("strAddEffect", "strStatusEffect", "strEventEffect")
NOT_SELECTED = ("strNameEffect",)
GROUP = re.compile(r"[A-Za-z0-9_+.-]{1,120}\Z", re.ASCII)
ID = re.compile(r"[1-9][0-9]{0,11}\Z", re.ASCII)

def empty(state: str) -> dict:
    return {
        "schema": SCHEMA, "state": state, "logical_path": LOGICAL,
        "runtime_authority": False, "fields": list(FIELDS),
        "not_selected_fields": list(NOT_SELECTED),
        "raw_rows": 0, "valid_rows": 0, "rows_with_media": 0,
        "duplicate_ids": [], "invalid_rows": [], "groups": {}, "rows": {},
        "field_group_counts": {k: 0 for k in FIELDS},
    }

def collect(root: Path) -> dict:
    root = Path(root)
    path = choose(root, LOGICAL)
    if path is None:
        return empty("source_missing")
    out = empty("read")
    out["actual_path"] = path.relative_to(root).as_posix()
    if not 0 < path.stat().st_size <= MAX_BYTES:
        out["state"] = "invalid_source_length"
        return out
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    out["sha256"] = digest
    if len(data) > MAX_BYTES or filehash(path, MAX_BYTES) != digest:
        raise ValueError("SkillStatus source changed during raw candidate read")
    try:
        text = data.decode("utf-8-sig")
    except UnicodeError:
        out["state"] = "invalid_source_encoding"
        return out
    if "\x00" in text:
        out["state"] = "invalid_source_encoding"
        return out
    if any(len(line) > 32768 for line in text.splitlines()):
        out["state"] = "invalid_source_row_length"
        return out
    reader = csv.reader(io.StringIO(text), delimiter="\t", quoting=csv.QUOTE_NONE)
    header = next(reader, [])
    required = ("dwSkillID", *FIELDS, *NOT_SELECTED, "dwTurnAmount", "dwScreen", "dwCard", "bShow", "eIsGoodStatus")
    if any(header.count(k) != 1 for k in required):
        out["state"] = "invalid_source_header"
        return out
    pos = {k: header.index(k) for k in required}
    all_valid: dict[str, dict] = {}
    seen = set()
    dup = set()
    for line_no, row in enumerate(reader, 2):
        out["raw_rows"] += 1
        if out["raw_rows"] > MAX_ROWS:
            fail = empty("source_row_budget_exceeded")
            fail.update(actual_path=out["actual_path"], sha256=digest)
            return fail
        rid = row[pos["dwSkillID"]] if len(row) > pos["dwSkillID"] else ""
        if not ID.fullmatch(rid):
            out["invalid_rows"].append({"line": line_no, "id": rid[:40], "reason": "invalid_id"})
            continue
        if rid in seen:
            dup.add(rid)
            all_valid.pop(rid, None)
            continue
        seen.add(rid)
        if len(row) != len(header):
            out["invalid_rows"].append({"line": line_no, "id": rid, "reason": "wrong_column_count"})
            continue
        refs = {}
        invalid = None
        for key in FIELDS:
            raw = row[pos[key]]
            if raw.casefold() in ("", "0", "null"):
                continue
            if not GROUP.fullmatch(raw) or raw in (".", ".."):
                invalid = key
                break
            refs[key] = raw.casefold()
        if invalid:
            out["invalid_rows"].append({"line": line_no, "id": rid, "reason": "invalid_group_name", "field": invalid})
            continue
        all_valid[rid] = {
            "row_sha256": canonical(row),
            "refs": refs,
            "raw_turns": row[pos["dwTurnAmount"]],
            "raw_screen": row[pos["dwScreen"]],
            "raw_card": row[pos["dwCard"]],
            "raw_show": row[pos["bShow"]],
            "raw_good": row[pos["eIsGoodStatus"]],
            "name_field_present": row[pos["strNameEffect"]].casefold() not in ("", "0", "null"),
        }
    out["duplicate_ids"] = sorted(dup)
    out["valid_rows"] = len(all_valid)
    field_groups = collections.defaultdict(set)
    group_refs = collections.defaultdict(list)
    for rid, values in all_valid.items():
        refs = values["refs"]
        if not refs:
            continue
        out["rows"][rid] = values
        for field, name in refs.items():
            field_groups[field].add(name)
            group_refs[name].append({"raw_skill_id": rid, "field": field})
    out["rows_with_media"] = len(out["rows"])
    out["groups"] = {k: v for k, v in sorted(group_refs.items())}
    out["field_group_counts"] = {k: len(field_groups[k]) for k in FIELDS}
    out["state_event_groups"] = len(field_groups["strStatusEffect"] | field_groups["strEventEffect"])
    out["name_field_rows_not_selected"] = sum(v["name_field_present"] for v in all_valid.values())
    # All IDs with duplicates stay excluded, even an apparently good first row.
    if out["invalid_rows"] or dup:
        out["state"] = "read_with_rejected_rows"
    return out

def attach_prepared(candidate: dict, all_groups: dict, runtime_names: set[str], stage: Path) -> dict:
    """Report private cache work, not runtime groups. Never expose a candidate-only
    atlas as a member of effects.json/groups or any authoritative recipe."""
    extra = set(candidate["groups"]) - runtime_names
    receipts = {}
    counts = collections.Counter()
    extra_counts = collections.Counter()
    private_atlases = {}
    for name in candidate["groups"]:
        g = all_groups.get(name, {})
        status = g.get("status", "not_prepared")
        r = {"same_group_as_runtime_selection": name not in extra, "status": status}
        for key in ("source", "source_content_signature", "expected_files", "texture_only_candidates", "sourceErrors", "sourceUnbound", "error"):
            if key in g:
                r[key] = g[key]
        if g.get("src"):
            r["actual_atlas_generated"] = True
            if name in extra:
                digest = filehash(stage / g["src"])
                r["private_work_atlas"] = "atlases/" + digest + ".webp"
                r["private_work_atlas_sha256"] = digest
                r["private_work_atlas_bytes"] = (stage / g["src"]).stat().st_size
                private_atlases[digest] = r["private_work_atlas_bytes"]
        else:
            r["actual_atlas_generated"] = False
        receipts[name] = r
        counts[status] += 1
        if name in extra:
            extra_counts[status] += 1
    return {
        **candidate, "receipts": receipts,
        "summary": {
            "state": candidate["state"], "source_rows": candidate["raw_rows"],
            "rows_with_media": candidate["rows_with_media"],
            "raw_groups": len(candidate["groups"]), "candidate_only_groups": len(extra),
            "shared_existing_selection": len(candidate["groups"]) - len(extra),
            "by_status": dict(sorted(counts.items())),
            "candidate_only_by_status": dict(sorted(extra_counts.items())),
            "candidate_only_unique_atlas_bytes": sum(private_atlases.values()),
            "candidate_only_actual_atlases": sum(receipts[k]["actual_atlas_generated"] for k in extra),
            "runtime_authority": False,
        },
    }

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root", type=Path, required=True)
    a=p.parse_args()
    print(json.dumps(collect(a.root.resolve()), ensure_ascii=True, separators=(",", ":")))

if __name__ == "__main__":
    main()
