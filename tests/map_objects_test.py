"""Self-authored DMAP and atlas samples; no original art in this repository."""
import argparse, json, os, struct, subprocess, tempfile
from pathlib import Path
from world_water_test import put,dds
from map_ambient_test import cue,dmap
P=Path(__file__).resolve().parents[1]
def cover(key,ani='ani/object.ani',interval=100):
    b=bytearray(424);struct.pack_into('<I',b,0,4)
    ref=ani.encode();b[4:4+len(ref)]=ref;s=key.encode();b[264:264+len(s)]=s
    struct.pack_into('<8i',b,392,4,3,2,1,9,13,interval,0)
    return b
def fx(key):
    b=bytearray(100);struct.pack_into('<I',b,0,19);s=key.encode();b[4:4+len(s)]=s;struct.pack_into('<ii6f',b,68,210,401,0,0,0,1,1,1);return b
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',default='godot');o=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-object-frames-') as folder:
        d=Path(folder);r=d/'local';env=dict(os.environ,HOME=folder,XDG_DATA_HOME=str(d/'home'),XDG_CONFIG_HOME=str(d/'settings'),XDG_CACHE_HOME=str(d/'cache'))
        pul=bytearray(276);pul[:6]=b'Puzzle';pul[8:17]=b'ani/a.ani';struct.pack_into('<II2H',pul,264,2,1,0,0)
        put(r,'map/puzzle/a.pul',pul);put(r,'ani/a.ani',b'[Puzzle0]\nFrame0=data/floor.dds\n');put(r,'data/floor.dds',dds(10))
        def section(k,frames):return ('['+k+']\nFrameAmount='+str(len(frames))+'\n'+''.join('Frame%d=%s\n'%(i,s) for i,s in enumerate(frames))).encode()
        fs=['data/props/f'+str(i)+'.dds' for i in range(3)];ref=section('form.tga',fs);ani=put(r,'ani/object.ani',ref)
        pic=[put(r,x,dds(i*9+1)) for i,x in enumerate(fs)]
        dmap(r,'normal',[cover('form.tga'),cover('form.tga'),fx('my_fx'),cue('sound/made-loop.wav')])
        dmap(r,'unsound',[struct.pack('<I',71234)+cover('form.tga')]);dmap(r,'partial',[cover('form.tga'),struct.pack('<I',71234)+cover('form.tga')]);dmap(r,'notani',[cover('form.tga','ani/../unsafe.ani')]);dmap(r,'timing',[cover('form.tga',interval=1)])
        count=0
        def run(ids):
            p=subprocess.run([o.godot,'--headless','--audio-driver','Dummy','--path',str(P),'-s','res://tools/map_objects_probe.gd','--','--source='+str(r),'--maps='+','.join(ids)],env=env,capture_output=True,text=True,timeout=120,check=True)
            return json.loads(next(x[len('MAP_OBJECTS '):] for x in p.stdout.splitlines() if x.startswith('MAP_OBJECTS ')))
        def check(v):
            nonlocal count
            assert v;count+=1
        x=run(['normal','unsound','partial','notani','timing']);v=x['normal']
        check(v['cover_placements']==v['runtime_sprites_with_exact_bindings']==2 and v['render']['animated']==2 and all(z['count']==3 and z['changes'] and z['wraps'] for z in v['animation']))
        check(v['first_examples'][0]['pivot']==[9,13] and v['first_examples'][0]['cell']==[4,3] and v['first_examples'][0]['source_frames']==fs)
        check(v['type19_keys']=={'my_fx':1} and not v['type19_rendered'])
        check(x['unsound']['runtime_sprites_with_exact_bindings']==0 and x['unsound']['unknown']==71234 and x['partial']['runtime_sprites_with_exact_bindings']==1)
        check(x['notani']['invalid']==[0] and x['timing']['runtime_sprites_with_exact_bindings']==1 and not x['timing']['animation'])
        pic[2].unlink();v=run(['normal'])['normal'];check(v['render']['partial']==2 and v['render']['drawn']==2 and not v['animation'])
        pic[0].unlink();v=run(['normal'])['normal'];check(not v['render']['drawn'] and v['cover_placements']==2)
        pic[0].write_bytes(dds(1));pic[2].write_bytes(dds(19));ani.write_bytes(ref+ref);v=run(['normal'])['normal'];check(not v['render']['drawn'])
        ani.write_bytes(ref.replace(b'Frame1=',b'Frame9='));v=run(['normal'])['normal'];check(not v['render']['drawn'])
        ani.write_bytes(ref.replace(fs[1].encode(),b'/private/external.dds'));v=run(['normal'])['normal'];check(not v['render']['drawn'])
        print('MAP_OBJECTS_SYNTHETIC',count)
if __name__=='__main__':main()
