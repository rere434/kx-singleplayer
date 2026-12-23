#!/usr/bin/env python3
"""可复制的开局诊断反例；夹具数据全原创，真实根仅供可选只读认证。"""
import argparse, os, sys, subprocess, tempfile, struct, json, zlib, binascii, hashlib, shutil
from pathlib import Path
T=Path(__file__).resolve().parents[2];sys.path.insert(0,str(T/'tools'))
import preflight_local as p
def png():
    def chunk(name,v):
        return struct.pack('>I',len(v))+name+v+struct.pack('>I',binascii.crc32(name+v)&0xffffffff)
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1,1,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b'\0\x1a\x78\x32\xff'))+chunk(b'IEND',b'')
def put(root,rel,blob):
    f=root/rel;f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(blob)
def make_map(root,id_,*args):
    blocked='closed' in args
    d=bytearray(276+6*2+4+8);struct.pack_into('<I',d,0,1005);name=b'map/puzzle/t.pul';d[8:8+len(name)]=name;struct.pack_into('<II',d,268,2,1)
    if blocked:struct.pack_into('<H',d,276,1);struct.pack_into('<H',d,282,1)
    put(root,'map/map/'+id_+'.dmap',d)
    pu=bytearray(274);pu[:8]=b'PUZZLE2\0';pu[8:17]=b'ani/t.ani';struct.pack_into('<IIH',pu,264,1,1,1)
    put(root,'map/puzzle/t.pul',pu);put(root,'ani/t.ani',b'[Puzzle1]\r\nFrame0=data/map/test.png\r\n')
    put(root,'data/map/test.png',png() if 'broken' not in args else b'\x89PNG\r\n\x1a\n')
def tree(root):
    return sorted((q.relative_to(root).as_posix(),q.stat().st_size,hashlib.sha256(q.read_bytes()).hexdigest()) for q in root.rglob('*') if q.is_file() and not q.is_symlink())
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',required=True);ap.add_argument('--asset-root');ap.add_argument('--fx-cache');a=ap.parse_args()
    checks=0
    def test(v,k):
        nonlocal checks
        if not v:raise AssertionError(k)
        checks+=1;print('PASS',k,flush=True)
    def run(root,code,id_='bamboo',extra=(),engine=True):
        q=[sys.executable,'-B',str(T/'tools/playcheck.py'),'--root',str(root),'--map',id_,'--json',*extra]
        if engine:q+=['--godot',a.godot]
        z=subprocess.run(q,capture_output=True,text=True,timeout=170);d=json.loads(z.stdout)
        test(z.returncode==code,(id_,z.returncode,code,d['rows']))
        return {r['feature']:r for r in d['rows']},d
    with tempfile.TemporaryDirectory(prefix='kx-play-route-') as tmp:
        mainroot=Path(tmp)/'开户 资料〔中文〕';inner=mainroot/'Client';make_map(inner,'bamboo')
        put(mainroot,'data/launcher.log',b'fixture');before=tree(mainroot)
        rr,_=run(mainroot,2,engine=False)
        test('Client' in rr['素材根']['next'],'顶层 data 日志不掩盖内层 Client')
        rr,_=run(inner,3,engine=False);test(rr['普通战整条路线']['state']=='unchecked','没运行引擎不算通过')
        rr,_=run(inner,1,'absent');test(rr['原图进入']['state']=='absent' and rr['原图进入']['first']=='map/map/absent.dmap','① 没源文件；未模拟原战')
        test(before==tree(mainroot),'全程不写入原目录或存档')
        # Both signatures pass the old check but contain deliberately truncated bytes;
        # do not let 4/4 source headers imply old engine geometry can be rendered.
        for i in (1,2):
            put(inner,f'c3/3dbattle/6000/{i}.c3',b'MAXFILE C3 00001FAKE'+struct.pack('<I',0))
            d=bytearray(128);d[:8]=b'DDS |\0\0\0';struct.pack_into('<II',d,12,1,1);put(inner,f'c3/3dbattle/6000/{i}.dds',d)
        old=p.examine(inner,['bamboo']);test(all(old['source_checks']['arena_6000_source_headers'].values()),'反例在旧版战场签名核对的确是4/4')
        rr,d=run(inner,1);test(rr['该图敌群']['state']=='absent' and rr['该图敌群']['first']=='ini/EudemonType.ini' and '普通战斗' not in rr,'地图/两件战场头齐但尚无敌表，正式入口不借示例队开战')
        if a.asset_root:
            # Private test inputs are copied only into the TemporaryDirectory, never into the repo.
            real=Path(a.asset_root)
            for rel in ['ini/EudemonType.ini','ini/monstertype.ini']:
                (inner/rel).parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(real/rel,inner/rel)
            for look in (469,470):
                for name in ('1.c3','1.dds','100.c3','401.c3','320.c3','330.c3'):
                    rel=f'c3/monster/{look}/{name}';(inner/rel).parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(real/rel,inner/rel)
            (inner/'c3/monster/469/401.c3').unlink()
            rr,d=run(inner,1);test(rr['该图敌群']['first']=='c3/monster/469/401.c3' and rr['该图敌群']['state']=='absent' and '普通战斗' not in rr,'正式敌缺攻击动作，不误为什么FX或地图坏了')
            put(inner,'c3/monster/469/401.c3',b'MAXFILE C3 00001FAKE'+struct.pack('<I',0))
            rr,d=run(inner,1);test(rr['该图敌群']['state']=='cannot_use' and rr['该图敌群']['first']=='c3/monster/469/401.c3','同一路径有文件头但骨骼动作未通过')
            shutil.copyfile(real/'c3/monster/469/401.c3',inner/'c3/monster/469/401.c3')
            rr,d=run(inner,1);test(rr['原战场6000']['state']=='cannot_use' and rr['原战场6000']['first']=='c3/3dbattle/6000/1.c3','② 同名签名正确却不含可用网格，给精确组件')
            test(rr['普通战斗']['state']=='tested' and d['facts']['battle']['hit'],'恢复正式敌，可以战斗；坏背景并非规则算不动')
            test(rr['战场音乐']['state']=='absent' and rr['样例技能特效与音效']['state']=='unchecked','缺BGM与未选缓存分开')
        rr,d=run(inner,1,extra=['--fx-cache',str(mainroot/'无此缓存')]);test(rr['指定技能缓存']['state']=='absent' and d['encounter_signals']==1,'显式缺缓存不掩盖其他地图或遇敌诊断')
        make_map(inner,'tour');rr,d=run(inner,1,'tour')
        test(rr['该图普通遭遇']['state']=='not_connected' and d['encounter_signals']==0 and '普通战斗' not in rr,'③ 实地形能走但未接普通遭遇；没有强开战伪装通过')
        make_map(inner,'bamboo','closed');rr,d=run(inner,1);test(rr['原图进入']['state']=='cannot_use' and d['encounter_signals']==0,'地形有图而碰撞格全封闭，不能进入')
        make_map(inner,'bamboo','broken');rr,d=run(inner,1)
        test(rr['原图进入']['first']=='data/map/test.png' and rr['原图进入']['state']=='cannot_use','图片签名有但不能解码')
        (inner/'data/map/test.png').unlink();rr,d=run(inner,1);test(rr['原图进入']['first']=='data/map/test.png' and rr['原图进入']['state']=='absent','相同路径缺失与解码失败分开')
        if hasattr(os,'symlink'):
            try:(inner/'sound').symlink_to(mainroot/'data',target_is_directory=True)
            except OSError:pass
            else:
                rr,d=run(inner,2);test(any('链接' in x['why'] for x in rr.values()),'源路径有链接时拒绝实测不越界')
    if a.asset_root:
        args=['--fx-cache',a.fx_cache] if a.fx_cache else []
        rr,d=run(Path(a.asset_root),1,'bamboo',args);test(rr['普通战斗']['state']=='tested' and d['encounter_signals']==1 and d['facts']['battle']['end']=='win','④真实竹林走到遇敌并以实际规则胜出')
        test(rr['六个示范外观']['state']=='tested' and rr['原战场6000']['state']=='tested' and rr['战场音乐']['state']=='tested','六个真实待机、6000网格与音乐解码')
        test(rr.get('探索画面缺页',{}).get('first','').endswith('.dds'),'给出竹林缺页首个真实DDS相对路径')
        if a.fx_cache:test(rr['样例技能音效']['state']==rr['样例技能画面']['state']=='tested','指定缓存实技能760023图集和音效实际派发')
    print(f'PLAYCHECK_TEST {checks}/{checks} PASS')
if __name__=='__main__':main()
