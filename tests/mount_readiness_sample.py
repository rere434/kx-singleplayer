#!/usr/bin/env python3
"""Actual read-only sample audit; never make a player, purchase, or edit a save.
Run explicitly with private sample files. Outputs only summary/count/hash checks.
"""
from pathlib import Path
import argparse, hashlib, json, os, subprocess, tempfile, sys
p=argparse.ArgumentParser()
p.add_argument('--source',required=True)
p.add_argument('--save',required=True)
p.add_argument('--godot',default='godot')
a=p.parse_args(); base=Path(__file__).resolve().parent.parent
source=Path(a.source).resolve(strict=True); slot=Path(a.save).resolve(strict=True)
watched=[slot,*[source/f for f in ('version.dat','ini/EudemonType.ini','ini/DblCultivationType.ini','ini/MountReq.ini','ini/MountReq.dat','ini/MountScale.ini','ini/MountHeadPos.ini','_manifest/manifest_full.tsv.gz','c3/mount/41001/1.c3','c3/mount/41001/1.dds','c3/mount/41001/100.c3','c3/mount/41001/120.c3')]]
def digest(p): return hashlib.sha256(p.read_bytes()).digest()
before={q:digest(q) for q in watched}
checks=[]
def ck(x,label):
    checks.append((bool(x),label))
with tempfile.TemporaryDirectory(prefix='kx-mount-readonly-test-') as home:
    env=dict(os.environ, HOME=home, XDG_DATA_HOME=home+'/data', XDG_CONFIG_HOME=home+'/config', XDG_CACHE_HOME=home+'/cache')
    def run(args,code=0):
        cp=subprocess.run([a.godot,'--headless','--audio-driver','Dummy','--path',str(base),'-s','tools/mount_readiness.gd','--',*args],env=env,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=90)
        ck(cp.returncode==code,'actual CLI exit '+str(code)); ck('SCRIPT ERROR' not in cp.stderr+cp.stdout,'no engine script errors')
        lines=[l for l in cp.stdout.splitlines() if l.startswith('{')]
        return json.loads(lines[-1]) if lines else {}
    report=run(['--source='+str(source),'--save='+str(slot),'--detail=full'])
    ck(report.get('schema')=='kx.mount-readiness/1','schema')
    ck(report.get('source_client')=='5670','real client source')
    ck(report['source_mount_species_rows']==189 and report['source_unique_mount_groups']==183,'actual source mount identities/groups')
    ck(report['physical_mount_groups']==3 and report['physical_unique_type_groups']==['41001'],'real local group, single unique type')
    ck({x['group'] for x in report['physical_unidentified_groups']}=={'801001','802001'},'unowned unnamed raw groups not guessed')
    ck(report['target_manifest_groups']==106 and report['target_manifest_state']=='path_index_only_not_decoded','actual 205644-path manifest distinct mount group count')
    ck(report['selected_slot']['status']=='formal_slot_read_only' and report['selected_slot']['unchanged_during_read']==True and report['selected_slot']['owned']==[],'prior real formal test slot has no actual mount')
    ck(not report['real_riding_implemented'] and not report['real_special_battle_slot_implemented'] and not report['save_written'] and not report['source_written'],'no grant/write/feature claim')
    specs={r['type']:r for r in report['species']}
    reviewed=[r for r in specs.values() if r.get('review',{}).get('purchase_scope')=='optional_riding_reserve']
    ck(len(reviewed)==13,'13 independently reviewed riding-reserve offers')
    ck(all(not r['local_exact_directory'] and r['target_index_paths']==0 for r in reviewed),'13/13 actual and target missing exact mount folder')
    ck(all(r['scale_group_valid'] and len(r['scale_raw_pairs'])>=5 and not r['ride_on_dat'] and not r['ride_on_ini'] and r['head_position'] is None for r in reviewed),'actual scale table but absent exact pose/head maps')
    ck(all(not r['ride_admitted'] for r in specs.values()),'all remain formal ride-ineligible')
    deer=specs['413100']; md=deer['media']
    ck(deer['mount']=='41001' and deer['target_index_paths']>0 and deer['local_exact_directory'] and deer['same_stem_pair_count']==5,'correct actual deer identity and peer pair presence')
    ck(md['status']=='actual_decoded_default_pair' and md['bones']==79 and md['named_anchor'] and md['verified_actions']['idle']==41 and md['verified_actions']['run']==6,'real original C3/DDS/v_mount and same-source idle/run decoding')
    ck(not deer['scale_group_valid'] and deer['head_position'] is None and not deer['ride_on_dat'] and report['decoded_group_probes']==1,'deer cannot ride despite exact body; just one default pair probed')
    ck(deer['deer_authority_conflict']['client_value']==100 and deer['deer_authority_conflict']['historical_reviewed_official_value']==110,'historical same-field official conflict retained, not auto-blended')
    raw=report['bima_wen']['raw_curve']
    ck(raw['ok'] and len(raw['type4'])==250 and {str(k):v for k,v in raw['rows_by_type'].items()}=={'1':250,'2':250,'4':250},'actual independent 250 type4 rows')
    star={x['level']:x['minimum_mount_stars'] for x in raw['type4']}
    ck({k:star[k] for k in (1,49,50,59,60,100,130,160,180,190,200,250)}=={1:105,49:105,50:90,59:90,60:89,100:86,130:80,160:71,180:64,190:60,200:59,250:50},'exact known type4 gates, historical 190+ mismatch separated')
    ck(raw['type4'][0]['upgrade_xp']==81 and raw['type4'][249]['upgrade_xp']==2600000000,'non-truncated 64-bit XP fields')
    ck(report['bima_wen']['source_role_mode']=='unimplemented_no_auto_registration','no fake rider occupation')
    # Default summary has no full raw table, scale value pairs, or private paths.
    brief=run(['--source='+str(source)])
    ck(brief['selected_slot']['status']=='not_selected','default never selects actual user slot')
    bc=brief['bima_wen']['raw_curve']
    ck(bc['level_count']==250 and 'type4' not in bc and len(bc['representative_levels'])==15,'default short raw curve proof only')
    ck(all('scale_raw_pairs' not in r for r in brief['species'] if not r.get('original_type_row_missing_or_ambiguous')),'raw details explicit only')
    dump=json.dumps(brief,ensure_ascii=False)
    ck(str(source) not in dump and str(slot) not in dump,'no private source or slot path in default report')
    miss=run(['--source='+str(source),'--type=99999999'],2)
    ck(miss.get('status')=='type_not_uniquely_linked','unmapped type rejects')
    bad=run(['--source='+str(source/'nonexistent')],2)
    ck(bad.get('status')=='unusable_source','invalid source rejects')
ck(all(digest(q)==old for q,old in before.items()),'all watched original files and slot byte-identical')
bad=[label for ok,label in checks if not ok]
print('MOUNT_READINESS_SAMPLE',json.dumps({'checks':len(checks),'errors':bad},ensure_ascii=False))
sys.exit(bool(bad))
