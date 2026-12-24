"""Original 5670 source and controlled malformed rows; self-contained scratch roots."""
import argparse
import csv
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

PROJECT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(PROJECT/'tools'))
import pet_batch_media as media
from plain_config import choose

def run(root,extra):
    original=['6101365','6101361','6101354','6101359','6101380','6101358']
    good=media.audit_source(root,original)
    assert len(good['matched'])==54 and not good['missing_or_changed']
    assert len(good['active_groups'])==14 and len(good['required_groups'])==16
    assert 'pet_fire' not in good['required_groups'] and 'null' not in good['required_groups']
    assert len(good['status_dependencies'])==18 and set(sum(good['status_dependencies'].values(),[]))=={'beat_607s','eudskill_dead_cyc'}
    assert len(media.audit_source(root,['6101359'])['matched'])==9 and media.audit_source(root,[])['matched']=={}
    report=media.preflight(root,good,extra)
    assert len(report['body_candidates'])==7
    assert all(k.get('required_cast_action') in (401,950) for k in report['body_candidates'].values())
    if report['source_target_manifest']=='historical_target_not_current_files':
        assert sum(len(report['media'][k]['expected_files']) for k in good['active_groups'])==163
        assert report['media']['beat_607s']['expected_files']==[]
        assert len(report['media']['eudskill_dead_cyc']['expected_files'])==5
        assert all(report['body_candidates'][k]['target_listed_cast_action'] is False for k in ('100800','403000','300200'))
    with tempfile.TemporaryDirectory(prefix='kx-pet-batch-media-test-') as tmp_:
        temp=Path(tmp_);source=temp/'root'
        rels=['ini/sdb_tsv/MagicType.tsv','ini/sdb_tsv/SkillStatus.tsv','ini/MagicExplain.ini']
        for rel in rels:
            q=source/rel;q.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(choose(root,rel),q)
        # Exact source with no bodies or effects may prepare source candidates;
        # no source resource readiness is invented.
        (source/'c3/effect').mkdir(parents=True)
        empty=media.preflight(source,media.audit_source(source,original))
        assert len(empty['matched'])==54 and all(m['state']=='source_group_missing' for m in empty['media'].values())
        assert all(v['state']=='source_files_missing' for v in empty['body_candidates'].values())
        # Plain overlay with one altered rank cuts only that root at that rank.
        dst=source/'ini_明文/sdb_tsv/MagicType.tsv';dst.parent.mkdir(parents=True)
        orig=source/rels[0]
        with orig.open(encoding='utf-8-sig',newline='') as f:
            table=csv.DictReader(f,delimiter='\t');head=table.fieldnames;rows=list(table)
        with dst.open('w',encoding='utf-8',newline='') as f:
            w=csv.DictWriter(f,delimiter='\t',fieldnames=head);w.writeheader()
            for row in rows:
                if row['idType']=='6101365' and row['uLevel']=='4':
                    row={**row,'dwCostMp':'801'}
                w.writerow(row)
        weak=media.audit_source(source,original)
        assert weak['skills']['6101365']['matched_grades']==[1,2,3] and len(weak['matched'])==48
        dst.unlink()
        # Unexpected status on originally stateless root must not be accepted.
        saved=(source/rels[1]).read_bytes()
        with (source/rels[1]).open(encoding='utf-8-sig',newline='') as f:
            table=csv.DictReader(f,delimiter='\t');head=table.fieldnames;sr=list(table)
        first=next(row for row in sr if row['dwSkillID']=='610135901')
        with (source/rels[1]).open('w',encoding='utf-8',newline='') as f:
            w=csv.DictWriter(f,delimiter='\t',fieldnames=head);w.writeheader();w.writerows(sr);w.writerow({**first,'dwSkillID':'610136101'})
        weak=media.audit_source(source,original)
        assert len(weak['matched'])==45 and weak['skills']['6101361']['matched_grades']==[]
        (source/rels[1]).write_bytes(saved)
        # Actual prepare path, source root isolated, all C3/DDS absent.
        cache=temp/'cache'
        cmd=[sys.executable,str(PROJECT/'tools/fx_prepare.py'),'--root',str(source),'--cache',str(cache),'--portable','--skills',*good['skills']]
        p=subprocess.run(cmd,cwd=PROJECT,capture_output=True,text=True,timeout=120)
        assert p.returncode==0,p.stderr[-1500:]
        result=json.loads((cache/'effects.json').read_text())
        batch=result['petBatchMediaCandidates']
        assert len(batch['matched'])==54 and result['admission']['independent_owned_pet_batch_source_ranks']==54
        assert all(batch['prepared_group_states'][k]=='source_group_missing' for k in batch['required_groups'])
        assert all(not v['source_bound'] for v in batch['media_proofs'].values())
        assert len(batch['required_groups'])==16 and result['incremental']['groups_baked']==0
        assert result['statusDependencies']['6101359']==['beat_607s'] and result['statusDependencies']['6101358']==['eudskill_dead_cyc']
        p=subprocess.run([sys.executable,str(PROJECT/'tools/fx_prepare.py'),'--root',str(source),'--cache',str(temp/'admitted'),'--portable','--admitted-only'],cwd=PROJECT,capture_output=True,text=True,timeout=120)
        assert p.returncode==0,p.stderr[-1500:]
        admitted=json.loads((temp/'admitted/effects.json').read_text());selection=json.loads((PROJECT/'tools/fx_admitted_rows.json').read_text())['rows']
        assert admitted['petBatchMediaCandidates']['cohorts']=={'m106':54,'m107':63,'m108':63} and len(admitted['petBatchMediaCandidates']['matched'])==180
        assert admitted['admission']['baseline_ordinary_ranks']==sum(v['scope']=='ordinary_school' for v in selection.values())
        assert admitted['admission']['baseline_training_ranks']==sum(v['scope']=='independent_training' for v in selection.values())
        assert all(admitted['petBatchMediaCandidates']['prepared_group_states'][k]=='source_group_missing' for k in good['required_groups'])

    print('PET_BATCH_MEDIA_GUARD exact54; active14; state2; source manifest; overlay rank cut; unexpected status block; actual explicit Prepare no fabricated media')

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--root',type=Path,required=True);p.add_argument('--extra-fx',type=Path)
    a=p.parse_args();run(a.root.resolve(),a.extra_fx.resolve() if a.extra_fx else None)
