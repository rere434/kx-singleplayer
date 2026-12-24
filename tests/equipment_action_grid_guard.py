"""Layout-only full production GUI, one load at multiple viewport sizes; writer intentionally denies."""
import argparse,json,hashlib,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    a=p.parse_args();raw=a.earned_slot.read_bytes();b=json.loads(raw)['profile']
    assert b['equipment_slots']['wrist']=='120000' and b['gold']==194 and b['local_spirit_shop']['balance']==91 and b['wins']==3
    h=Path(tempfile.mkdtemp(prefix='kx-grid-layout-actual-'));loc=h/'data/KXOfflineRPG/slot-01.json';loc.parent.mkdir(parents=True);loc.write_bytes(raw)
    (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
    print('PRIVATE_GRID_LAYOUT',h,flush=True)
    subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/equipment_action_grid_guard.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=480,check=True)
    assert json.loads(loc.read_bytes())['profile']==b and a.earned_slot.read_bytes()==raw
    print('EQUIPMENT_GRID_COLD same profile, no successful wear/payment; seed SHA256='+hashlib.sha256(raw).hexdigest())
if __name__=='__main__':run()
