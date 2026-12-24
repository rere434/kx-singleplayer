"""Seven further exact original pet source routes and actual material receipts."""
import argparse
import csv
import json
import shutil
import sys
import tempfile
from pathlib import Path

PROJECT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(PROJECT/'tools'))
import pet_batch_media as media
from plain_config import choose
from fx_group_cache import filehash

NEW=['6101355','6101367','6101383','6101360','6101345','6101373','6101371']

def run(root,extra,bite):
    new=media.audit_source(root,NEW);all_=media.audit_source(root)
    assert new['cohorts']=={'m107':63} and len(new['matched'])==63 and new['missing_or_changed']=={}
    assert all_['cohorts']=={'m106':54,'m107':63,'m108':63} and len(all_['matched'])==180
    assert len(new['active_groups'])==13 and len(new['required_groups'])==17 and len(new['status_dependencies'])==36
    assert len(new['add_dependencies'])==9 and set(sum(new['add_dependencies'].values(),[]))=={'bloodknife'}
    assert all('bloodknife' not in refs for refs in new['status_dependencies'].values())
    assert new['binding_unresolved']=={'windfire':'duplicate_original_group_parent_paths'}
    assert new['skills']['6101360']['species']=={'100200':'408'}
    assert new['skills']['6101360']['source_motion']==901 and new['skills']['6101345']['target_motion']==0
    assert all(new['skills'][k]['source_motion']==950 and new['skills'][k]['target_motion']==0 for k in ['6101383','6101373','6101371'])
    report=media.preflight(root,new,extra)
    assert len(report['body_candidates'])==22
    assert report['media']['windfire']['binding_state']=='unresolved_original_parent_paths'
    if report['source_target_manifest']=='historical_target_not_current_files':
        assert sum(len(report['media'][k]['expected_files']) for k in new['active_groups'])==89
        assert report['media']['windfire']['target_group_directories']==['c3/effect/monster/windfire','c3/effect/other/windfire']
        assert report['media']['eud_skill_sy_2']['expected_files'] and all(q.lower().endswith('.c3') for q in report['media']['eud_skill_sy_2']['expected_files'])
        assert report['body_candidates']['402200']['target_listed_cast_action'] is False
        assert report['body_candidates']['402400']['target_listed_cast_action'] is False

    # Even a seemingly usable cache group from a truncated original tree does
    # not resolve the historical same-name parent ambiguity.
    blocked=media.prepared_proofs(new,{'windfire':{'status':'ready','src':'no_file_needed.webp'}},{'windfire':(0,root,[])},[root],True,root)
    assert not blocked['windfire']['source_bound'] and blocked['windfire']['binding_reason']
    # Change V source status duration in an isolated copy. The exact client
    # row V is 2 even though the official guide text says 3; a silent edit
    # is not the original 5670 media candidate.
    with tempfile.TemporaryDirectory(prefix='kx-m107-media-test-') as tmp_:
        temp=Path(tmp_)
        for rel in ['ini/sdb_tsv/MagicType.tsv','ini/sdb_tsv/SkillStatus.tsv','ini/MagicExplain.ini']:
            dst=temp/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(choose(root,rel),dst)
        status=temp/'ini/sdb_tsv/SkillStatus.tsv'
        with status.open(encoding='utf-8-sig',newline='') as f:
            r=csv.DictReader(f,delimiter='\t');header=r.fieldnames;rows=list(r)
        with status.open('w',encoding='utf-8',newline='') as f:
            w=csv.DictWriter(f,delimiter='\t',fieldnames=header);w.writeheader()
            for row in rows:w.writerow({**row,'dwTurnAmount':'3'} if row['dwSkillID']=='610136005' else row)
        changed=media.audit_source(temp,NEW)
        assert changed['skills']['6101360']['matched_grades']==[1,2,3,4] and len(changed['matched'])==58

    if bite:
        cache=bite/'cache';src=bite/'root';r=json.loads((cache/'effects.json').read_text())
        batch=r['petBatchMediaCandidates']
        assert batch['cohorts']=={'m107':9} and len(batch['matched'])==9
        got=r['groups'];proven=batch['media_proofs']
        assert got['5_561_320']['status']=='ready' and got['monster408_403']['status']=='partial' and got['bloodknife']['status']=='partial'
        assert got['5_561_320']['frames']==62 and got['monster408_403']['frames']==32 and got['bloodknife']['frames']==44
        assert got['monster408_403']['missing']==['m0:长嘴鳄.tga'] and set(got['bloodknife']['missing'])=={'m2:10.tga','m3:10.tga'}
        assert not proven['eud_skill_sy_2']['source_bound']
        for key in ('5_561_320','monster408_403','bloodknife'):
            q=proven[key];g=got[key]
            assert q['source_bound'] and not g['extra']['inferMaterialLayers']
            assert filehash(cache/g['src'])==q['atlas_sha256']
            for rel,n,sha in q['source_files']:
                f=src/'c3/effect'/rel;assert f.stat().st_size==n and filehash(f)==sha
        print('M107 actual original three groups: 1 complete, 2 explicit partial, 0 inferred, exact source/atlas SHA verified')
    print('M107 source63 + M106 source54; active13/state3/add1; 22 candidate body paths; exact rank V mutation fails; windfire ambiguity fails')

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--root',type=Path,required=True);p.add_argument('--extra-fx',type=Path);p.add_argument('--bite-proof',type=Path)
    a=p.parse_args();run(a.root.resolve(),a.extra_fx.resolve() if a.extra_fx else None,a.bite_proof.resolve() if a.bite_proof else None)
