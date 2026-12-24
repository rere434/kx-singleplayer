"""Scene presence and identity differ: folder and file number never authorize a binding."""
import gzip,json,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import map_effect_catalog as m
def test():
    with tempfile.TemporaryDirectory() as td:
        d=Path(td);r=d/'client';r.mkdir();p=r/'_manifest';p.mkdir()
        names=['c3/effect/scene/map/a/1.c3','c3/effect/scene/map/a/1.dds','c3/effect/scene/map/b/9.dds','c3/effect/scene/map/../b/no.c3','c3/effect/scene/other/c/1.c3']
        with gzip.open(p/'manifest_full.tsv.gz','wt') as f:
            f.write('path\tsize_bytes\tincluded\n'+''.join(s+'\t120\t0\n' for s in names))
        report=d/'maps.log';report.write_text('header\nMAP_OBJECTS '+json.dumps({'map':{'ready':True,'type19_keys':{'a':2,'b':1}},'no':{'ready':False}}))
        keys=m.json_report(report);assert keys=={'a':2,'b':1}
        x=m.inspect(r,keys);assert x['matching_manifest_files']==3 and x['matching_local_files']==0 and x['placements']==3
        a=r/'C3'/'Effect'/'Scene'/'Map'/'A';a.mkdir(parents=True);(a/'1.C3').write_bytes(b'');(a/'1.DDS').write_bytes(b'')
        x=m.inspect(r,keys);assert x['rows'][0]['state']=='local_group_candidate' and x['rows'][0]['runtime_binding']=='unproven'
        assert x['rows'][0]['missing_listed']==[] and not x['rows'][0]['additional_local_files']
        other=a.parents[1]/'other'/'a';other.mkdir(parents=True);(other/'9.C3').write_bytes(b'')
        x=m.inspect(r,keys);assert x['rows'][0]['state']=='ambiguous_scene_groups'
        if sys.platform!='win32':
            (a/'escape.dds').symlink_to(report);(a/'1.dds').write_bytes(b'')
            x=m.inspect(r,keys);assert x['ambiguous_or_linked_entries_skipped']==2 and not x['rows'][0]['local_textures']
        for k,n in (('../x',1),('bad',True),('valid',-1),('x',30001)):
            report.write_text(json.dumps({'map':{'ready':True,'type19_keys':{k:n}}}))
            try:m.json_report(report)
            except ValueError:pass
            else:raise AssertionError('accepted invalid key or count')
        print('MAP_EFFECT_CATALOG_PASS')
if __name__=='__main__':test()
