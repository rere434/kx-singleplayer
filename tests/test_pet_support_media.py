"""M108 exact original support source, zero-round status proof, camera diagnostics."""
import argparse
import csv
import json
import shutil
import sys
import tempfile
import subprocess
from pathlib import Path

PROJECT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(PROJECT/'tools'))
import pet_batch_media as media
from plain_config import choose

NEW=['6101349','6101352','6101369','6101372','6101353','6101382','6101384']

def run(root,extra):
    new=media.audit_source(root,NEW);all_=media.audit_source(root)
    assert new['cohorts']=={'m108':63} and len(new['matched'])==63
    assert all_['cohorts']=={'m106':54,'m107':63,'m108':63} and len(all_['matched'])==180
    assert len(new['active_groups'])==14 and len(new['required_groups'])==18
    assert len(new['status_dependencies'])==36 and not new['add_dependencies']
    assert new['skills']['6101384']['matched_grades']==list(range(1,10)) and all(not k.startswith('6101384') for k in new['status_dependencies'])
    assert new['skills']['6101353']['source_motion']==612 and new['skills']['6101353']['camera_routes']=={'0':'Camera2','3':'EnterBattle'}
    assert all(p['target_motion']==0 for p in new['skills'].values())
    report=media.preflight(root,new,extra)
    assert len(report['body_candidates'])==8
    if report['source_target_manifest']=='historical_target_not_current_files':
        assert sum(len(report['media'][k]['expected_files']) for k in new['active_groups'])==108
        assert all(not report['media'][k]['expected_files'] for k in ('boss_come','lineup2-goldring1','button_strike1'))
        assert all(report['body_candidates'][k]['target_listed_cast_action'] is False for k in ('111300','403100','211700','202040','300900'))
    cams=report['camera_candidates']
    assert len(cams)==2 and all(not q['runtime_camera_authority'] for q in cams)
    assert cams[0]['source_phase']==0 and all(q['keys']==1 and q['duration_ms']==0 for q in cams[0]['variants'])
    assert cams[1]['source_phase']==3 and all(q['keys']==31 and q['duration_ms']==999 for q in cams[1]['variants'])
    assert len({q['source_sha256'] for c in cams for q in c['variants']})==3
    # Original source subset (no effect art or creature body). Test exact
    # actual EC files, then a deliberately ambiguous table in the copy.
    with tempfile.TemporaryDirectory(prefix='kx-m108-support-media-') as tmp_:
        temp=Path(tmp_);source=temp/'root'
        for rel in ['ini/sdb_tsv/MagicType.tsv','ini/sdb_tsv/SkillStatus.tsv','ini/MagicExplain.ini','ini/CameraTrack.ini']:
            dst=source/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(choose(root,rel),dst)
        for rel in {r for c in cams for v in c['variants'] for r in v['paths']}:
            dst=source/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(media.exact_path(root,rel),dst)
        (source/'c3/effect').mkdir(parents=True)
        out=subprocess.run([sys.executable,str(PROJECT/'tools/fx_prepare.py'),'--root',str(source),'--cache',str(temp/'cache'),'--portable','--skills',*NEW],cwd=PROJECT,capture_output=True,text=True,timeout=120)
        assert out.returncode==0,out.stderr[-1000:]
        result=json.loads((temp/'cache/effects.json').read_text());batch=result['petBatchMediaCandidates']
        assert batch['cohorts']=={'m108':63} and result['admission']['independent_owned_pet_m108_source_ranks']==63
        assert all(not p['source_bound'] for p in batch['media_proofs'].values()) and result['incremental']['groups_baked']==0
        assert batch['camera_candidates']==cams
        # True 5670 VI raw zero-round removal value is 1350. Replacing it
        # with the guide's 1400 silently is not exact original source.
        status=source/'ini/sdb_tsv/SkillStatus.tsv'
        with status.open(encoding='utf-8-sig',newline='') as f:
            rr=csv.DictReader(f,delimiter='\t');header=rr.fieldnames;rows=list(rr)
        with status.open('w',encoding='utf-8',newline='') as f:
            w=csv.DictWriter(f,delimiter='\t',fieldnames=header);w.writeheader()
            for row in rows:w.writerow({**row,'strStatusDesc':'当前剩余法力值减少1400。'} if row['dwSkillID']=='610138406' else row)
        changed=media.audit_source(source,NEW)
        assert changed['skills']['6101384']['matched_grades']==[1,2,3,4,5] and len(changed['matched'])==59
        cam_table=source/'ini/CameraTrack.ini'
        with cam_table.open('a',encoding='ascii') as f:f.write('\nCamera2\tec/Camera_EnterBattle.ec\t1\t1\n')
        x=media.camera_preflight(source,new)
        assert x[0]['variants'][0]['state']=='ambiguous_original_camera_route' and x[0]['variants'][1]['keys']==1
        file=source/'ec/Camera_EnterBattle_1.ec';file.write_bytes(b'controlled corrupted EC')
        x=media.camera_preflight(source,new)
        assert x[1]['variants'][1]['state']=='invalid_original_ec' and not x[1]['runtime_camera_authority']
    print('M108 exact source63 + old117; active14/state4, true zero-round9 no state group; 8 body candidates; original 4 camera variants/3 valid EC paths diagnostics only; actual empty media Prepare0; changed VI and ambiguous/bad EC refuse')

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--root',type=Path,required=True);p.add_argument('--extra-fx',type=Path)
    a=p.parse_args();run(a.root.resolve(),a.extra_fx.resolve() if a.extra_fx else None)
