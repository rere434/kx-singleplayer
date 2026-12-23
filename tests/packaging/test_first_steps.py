"""真实首屏按钮、文件选择回调与资料核验；临时用户目录，不写原件/角色存档。"""
import argparse, json, os, subprocess, tempfile
from pathlib import Path
from test_playcheck import make_map,put,tree
PROJ=Path(__file__).resolve().parents[2]
def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--godot',required=True);ap.add_argument('--asset-root')
    a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-first-steps-') as h:
        home=Path(h);base=home/'云盘 中文';wrap=base/'套一层'
        put(wrap,'data/启动器.log',b'log');make_map(wrap/'Client 中文','demo-tour')
        thin=base/'仅图表';put(thin,'ani/x.ani',b'[x]');put(thin,'data/example.png',b'original-test')
        for name,flag in [('坏地面','broken'),('竹林 缺战场',''),('竹林 坏战场','')]:
            p=base/name;make_map(p,'bamboo',flag)
        for i in [1,2]:
            put(base/'竹林 坏战场',f'c3/3dbattle/6000/{i}.c3',b'MAXFILE C3 00001FAKE')
            put(base/'竹林 坏战场',f'c3/3dbattle/6000/{i}.dds',b'DDS '+bytes(124))
        before=tree(base)
        env={**os.environ,'HOME':h,'XDG_DATA_HOME':str(home/'user'),'XDG_CACHE_HOME':str(home/'cache'),'XDG_CONFIG_HOME':str(home/'config'),'KX_FIRSTSTEP_FIXTURES':str(base),'KX_FIRSTSTEP_REAL':str(Path(a.asset_root).resolve(strict=True)) if a.asset_root else ''}
        r=subprocess.run([Path(a.godot).resolve(strict=True),'--headless','--audio-driver','Dummy','--path',PROJ,'--script','res://tests/first_steps_host.gd'],env=env,capture_output=True,text=True,timeout=150)
        print(r.stdout+r.stderr)
        line=next((x for x in r.stdout.splitlines() if x.startswith('FIRST_STEPS ')),None)
        assert r.returncode==0 and line and not json.loads(line.split(' ',1)[1])['failed'] and 'SCRIPT ERROR:' not in r.stderr
        assert before==tree(base),'source fixture modified'
        print('Fixture source bytes unchanged; native Linux Godot, not Windows or visual acceptance.')
if __name__=='__main__':main()
