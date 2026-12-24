"""Original-format authored map fixtures and silent PCM only; no client media is distributed."""
import argparse, io, json, os, struct, subprocess, tempfile, wave
from pathlib import Path
from world_water_test import put, dds
P=Path(__file__).resolve().parents[1]
def cue(name,x=1814,y=787):
    b=bytearray(280);struct.pack_into('<I',b,0,15);name=name.encode('ascii');b[4:4+len(name)]=name;struct.pack_into('<4i',b,264,x,y,1500,90);return b
def dmap(root,name,rows):
    b=bytearray(276);struct.pack_into('<I',b,0,1005);rel=b'map/puzzle/a.pul';b[8:8+len(rel)]=rel;struct.pack_into('<II',b,268,8,8)
    return put(root,'map/map/'+name+'.dmap',b+bytes((6*8+4)*8)+struct.pack('<II',0,len(rows))+b''.join(rows)+bytes(4))
def execute(root,env,opts,maps):
    args=[opts.godot,'--headless','--audio-driver','Dummy','--path',str(P),'-s','res://tools/map_ambient_probe.gd','--','--source='+str(root),'--maps='+','.join(maps)]
    if opts.supplement and root==opts.source:args.append('--supplement='+str(opts.supplement))
    p=subprocess.run(args,env=env,capture_output=True,text=True,timeout=120,check=True);return json.loads(next(x[12:] for x in p.stdout.splitlines() if x.startswith('MAP_AMBIENT ')))
def main():
    a=argparse.ArgumentParser();a.add_argument('--godot',default='godot');a.add_argument('--source',type=Path);a.add_argument('--supplement',type=Path);o=a.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-map-sound-') as temp:
        w=Path(temp);r=w/'original-authored';env=dict(os.environ,HOME=str(w),XDG_DATA_HOME=str(w/'userdata'),XDG_CONFIG_HOME=str(w/'config'),XDG_CACHE_HOME=str(w/'cache'))
        cuepath='sound/authored-loop.wav';rec=cue(cuepath);b=bytearray(276);b[:6]=b'Puzzle';f=b'ani/a.ani';b[8:8+len(f)]=f;struct.pack_into('<II2H',b,264,2,1,0,0)
        put(r,'map/puzzle/a.pul',b);put(r,'ani/a.ani',b'[Puzzle0]\nFrame0=data/a.dds\n');put(r,'data/a.dds',dds(1))
        good=dmap(r,'valid',[rec]);dmap(r,'absent',[]);dmap(r,'duplicate',[rec,rec]);dmap(r,'unknown',[struct.pack('<I',301)+rec]);dmap(r,'notloop',[cue('sound/plain.wav')]);dmap(r,'oddrel',[cue('sound/../else-loop.wav')])
        dmap(r,'truncated',[rec[:110]])
        wav=io.BytesIO()
        with wave.open(wav,'wb') as f:f.setparams((1,2,12000,0,'NONE','not compressed'));f.writeframes(bytes(12000*2))
        raw=wav.getvalue();audio=put(r,cuepath,raw)
        v=execute(r,env,o,['valid','absent','duplicate','unknown','notloop','oddrel','truncated'])
        assert v['valid']['audio']['playing'] and v['valid']['audio']['frames']==12000 and v['valid']['on_resume']=='local_room_loop'
        assert all(z['stops_when_hidden'] for z in v.values())
        assert all(not v[k]['audio']['playing'] for k in v if k!='valid') and v['duplicate']['audio']['source_count']==2
        assert v['unknown']['records']['status']=='unknown_object_layout' and v['oddrel']['records']['status']=='unknown_object_layout'
        assert v['valid']['audio']['raw_xy']==[1814,787] and v['valid']['audio']['raw_tail']==[1500,90]
        p=put(r,'sound/another-loop.wav',raw);audio.unlink();assert execute(r,env,o,['valid'])['valid']['audio']['state']=='missing_original'
        audio.symlink_to(p);assert execute(r,env,o,['valid'])['valid']['audio']['state']=='missing_original';audio.unlink()
        audio.write_bytes(raw[:120]);assert execute(r,env,o,['valid'])['valid']['audio']['state']=='invalid_or_unsupported_pcm'
        audio.write_bytes(raw);policy=w/'userdata/KXOfflineRPG/map_ambient.local.json';policy.parent.mkdir(parents=True,exist_ok=True);policy.write_text('{"enabled":false}')
        assert execute(r,env,o,['valid'])['valid']['audio']['state']=='disabled';policy.write_text('{"local_gain_db":5}')
        assert execute(r,env,o,['valid'])['valid']['audio']['state']=='invalid_local_settings'
        print('authored map: original typed sequence, 6 rejection paths, silence-only PCM playback start/stop/resume, swap and local options passed')
        policy.unlink()
        if o.source:
            v=execute(o.source,env,o,['bamboo','5topure05-01','southgate','hou-pk01']);print(json.dumps(v,ensure_ascii=False))
if __name__=='__main__':main()
