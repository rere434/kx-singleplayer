"""Hand-authored data/particle fixtures for an isolated local diagnostic.
These are not original KX artwork, native placement or gameplay tests.
"""
import csv,gzip,json,subprocess,sys,tempfile,unittest
from pathlib import Path
from PIL import Image
PROJECT=Path(__file__).resolve().parents[2]
sys.path[:0]=[str(PROJECT/'tools'),str(PROJECT/'tests')]
from formation_media_audit import audit,FIELDS
from audit_school_visual import G,S,A
from scene_prepare_test import c3_particle

def section(key,groups):
    return '[%s]\nEffect1=%s\nEffect2=%s\nEffect3=%s\n'%(key,*groups)

KEY='100001:1'
NAMES=('fixture_appear','fixture_persist','fixture_disappear')
def write_magic(root,variants):
    path=root/'ini_明文/sdb_tsv/MagicType.tsv';path.parent.mkdir(parents=True,exist_ok=True)
    cols=['idType','uLevel','uTarget',*G,*S,*A]
    with path.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,cols,delimiter='\t');w.writeheader()
        for overrides in variants:
            row={k:"NULL" for k in G|S};row.update({k:"0" for k in A})
            row.update(idType='100001',uLevel='1')
            row.update(dict(zip(FIELDS,['8','1','901','0','1','0','0','0','1','1','0','0','1000'])))
            row.update(overrides);w.writerow(row)
    return path

class Formation(unittest.TestCase):
    def setUp(self):
        self.t=tempfile.TemporaryDirectory(prefix='kx-formation-source-')
        self.root=Path(self.t.name)/'source';self.cache=Path(self.t.name)/'cache'
        self.ini=self.root/'ini_明文';self.ini.mkdir(parents=True)
        self.array=self.ini/'BattleArray.ini';self.array.write_text(section('10000101',NAMES))
        self.magic=write_magic(self.root,[{}])
        self.state=self.ini/'sdb_tsv/SkillStatus.tsv'
        self.state.write_text('dwSkillID\tstrStatusEffect\tstrEventEffect\tdwTurnAmount\n10000101\tnoconfirm074\tNULL\t0\n')
        lower=self.root/'ini';(lower/'sdb_tsv').mkdir(parents=True)
        for p in (lower/'BattleArray.ini',lower/'sdb_tsv/MagicType.tsv',lower/'sdb_tsv/SkillStatus.tsv'):p.write_bytes(b'old encrypted data')
        self.groups=self.root/'c3/effect/magic';self.groups.mkdir(parents=True)
        d=self.groups/NAMES[0];d.mkdir()
        c3_particle(d/'a.c3','a.dds');Image.new('RGBA',(8,8),(20,170,90,255)).save(d/'a.dds')
        m=self.root/'_manifest';m.mkdir()
        with gzip.open(m/'manifest_full.tsv.gz','wt') as f:
            f.write('path\n'+'\n'.join('c3/effect/Array/'+n+'/a.c3\nc3/effect/Array/'+n+'/a.dds' for n in NAMES)+'\n')
    def tearDown(self):self.t.cleanup()
    def call(self,*args,ret=0):
        p=subprocess.run([sys.executable,'-B',str(PROJECT/'tools/fx_prepare.py'),'--root',str(self.root),'--cache',str(self.cache),'--portable',*args],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=90)
        self.assertEqual(p.returncode,ret,p.stdout)
        return p.stdout
    def test_exact_links_only_and_source_overlay(self):
        r=audit(self.root)
        self.assertEqual(r['summary'],dict(roots=9,expected_ordinary_rows=108,valid_source_rows=1,unique_raw_groups=3,private_bake_groups=3,present_group_candidates=1,target_manifest_groups=3,target_manifest_files=6))
        self.assertEqual(r['rows'][KEY]['raw_independent_marker']['dwTurnAmount'],'0')
        self.assertTrue(r['zero_turn_marker_not_lifecycle_duration'])
        self.assertEqual([p['semantics'] for p in r['rows'][KEY]['slots']],['appearance_name_hint','persistent_name_hint','departure_name_hint'])
        self.assertTrue(all(p['timing_position']=='unverified' for p in r['rows'][KEY]['slots']))
        self.assertTrue(all(v['actual'].startswith('ini_明文/') for v in r['source_tables'].values()))
        self.assertEqual(r['groups'][NAMES[1]]['status'],'source_group_missing')
    def test_duplicate_bad_marker_wrong_skill_and_unsafe_slot(self):
        self.array.write_text(section('10000101',NAMES)*2)
        q=audit(self.root);self.assertFalse(q['rows'][KEY]['valid_source_contract']);self.assertEqual(q['source_tables']['array']['duplicate_keys'],['10000101'])
        self.assertFalse(q['private_lifecycle_bake_groups'])
        for bad in ('../outside','NULL','0'):
            self.array.write_text(section('10000101',(NAMES[0],bad,NAMES[2])))
            self.assertFalse(audit(self.root)['rows'][KEY]['valid_source_contract'])
        self.array.write_text(section('10000101',NAMES))
        self.state.write_text(self.state.read_text().replace('\t0\n','\t3\n'))
        self.assertIn('independent_zero_turn_status_marker_missing_or_changed',audit(self.root)['rows'][KEY]['errors'])
        self.state.write_text(self.state.read_text().replace('\t3\n','\t0\n'))
        write_magic(self.root,[{'uTarget':'1'}]);self.assertIn('original_formation_skill_row_missing_or_changed',audit(self.root)['rows'][KEY]['errors'])
        write_magic(self.root,[{},{}]);q=audit(self.root);self.assertEqual(q['source_tables']['skill']['duplicate_keys'],['10000101']);self.assertFalse(q['private_lifecycle_bake_groups'])
    def test_ambiguous_same_scope_and_no_lower_scope_guess(self):
        d=self.root/'c3/effect/other'/NAMES[0];d.mkdir(parents=True);c3_particle(d/'a.c3','a.dds')
        self.assertEqual(audit(self.root)['groups'][NAMES[0]]['status'],'source_directory_ambiguous')
    def test_private_bake_not_runtime_and_incremental(self):
        self.call('--formation-media-only')
        p=self.cache/'formation-effects.json';before=p.read_bytes();r=json.loads(before)
        self.assertEqual(set(r['groups']),set(NAMES))
        self.assertEqual(r['coverage']['ready'],1);self.assertIn('src',r['groups'][NAMES[0]])
        self.assertEqual(r['groups'][NAMES[1]]['status'],'source_group_missing')
        self.assertEqual(r['runtimePlayback'],'not_enabled')
        self.assertEqual(r['arrayDependencies'],{KEY:list(NAMES)})
        self.assertFalse((self.cache/'effects.json').exists())
        self.call('--formation-media-only');self.assertEqual(json.loads(p.read_text())['incremental']['groups_reused'],1)
        last=p.read_bytes();self.call('--skills','100001',ret=2);self.assertEqual(last,p.read_bytes())
        self.call('--formation-media-only','--allow-inferred-materials',ret=2)
        self.cache=Path(self.t.name)/'runtime-cache';self.call('--skills','100001')
        runtime=self.cache/'effects.json';original=runtime.read_bytes()
        self.call('--formation-media-only',ret=2);self.assertEqual(runtime.read_bytes(),original)
        self.assertFalse((self.cache/'formation-effects.json').exists())

if __name__=='__main__':unittest.main()
