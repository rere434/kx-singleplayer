"""Action table candidate diagnostics. Synthetic fixture files are not valid original art."""
import gzip,json,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from native_action_attachment_audit import audit,HEADER
def main():
 with tempfile.TemporaryDirectory(prefix='kx-action-proof-') as d:
  root=Path(d)
  p=root/'ini';q=root/'ini_明文';p.mkdir();q.mkdir()
  (p/'RoleWeapon3DEffect.ini').write_text('0003.0610.420.999=oldWrong\n')
  (q/'RoleWeapon3DEffect.ini').write_text('0003.0610.420.999=exact_group\n0003.0610.000.999=same_look_other_weapon\n9999.0610.420.999=wild_group\n0003.0901.420.999=duplicate\n0003.0901.420.999=other\n')
  (p/'Action3DEffect.ini').write_text('9999.0607.000.999=magic_307\n0003.0610.420.997=exact_other_context\n')
  (p/'ActionSound.ini').write_text('0003.420.0610=sound/exact\n9999.420.0610=sound/wild\n')
  motion=root/'c3/0003/420/610.c3';motion.parent.mkdir(parents=True);motion.write_bytes(HEADER+b'controlled file header only')
  sound=root/'sound';sound.mkdir();(sound/'exact.wav').write_bytes(b'RIFF\x04\x00\x00\x00WAVE')
  assets=root/'c3/effect/aux/exact_group';assets.mkdir(parents=True);(assets/'1.c3').write_bytes(b'toy');(assets/'1.dds').write_bytes(b'toy')
  m=root/'_manifest';m.mkdir()
  with gzip.open(m/'manifest_full.tsv.gz','wt',encoding='utf-8') as f:f.write('path\n'+'\n'.join('c3/effect/x/exact_other_context/'+x for x in ('1.c3','1.dds')))
  r=audit(root,['0003:420:610','0003:420:901','0003:000:607'])
  assert r['runtime_playback']=='not_enabled' and r['private_candidate_bake_groups']==['exact_group','exact_other_context']
  assert r['source_tables']['RoleWeapon3DEffect.ini']['actual_path']=='ini_明文/RoleWeapon3DEffect.ini'
  assert r['source_tables']['RoleWeapon3DEffect.ini']['duplicate_keys_removed']==1
  assert r['groups']['exact_group']['present_directories'][0]['dds']==1
  assert r['groups']['exact_other_context']['target_manifest_counts']=={'c3':1,'dds':1}
  matches={q['query']:q for q in r['queries']}
  assert matches['0003:420:901']['candidates']==[]
  assert matches['0003:000:607']['motion']['status']=='source_motion_missing'
  assert not matches['0003:000:607']['candidates'][0]['eligible_for_private_candidate_bake']
  assert any(v.get('group')=='wild_group' and not v['eligible_for_private_candidate_bake'] for v in matches['0003:420:610']['candidates'])
  assert all(v.get('group') not in ['oldwrong','same_look_other_weapon'] for v in matches['0003:420:610']['candidates'])
  ar=next(v for v in matches['0003:420:610']['candidates'] if v.get('sound_stem')=='sound/exact')
  assert ar['audio']['status']=='single_original_audio_candidate' and ar['audio']['runtime_playback']=='not_enabled'
  assert next(v for v in matches['0003:420:610']['candidates'] if v.get('sound_stem')=='sound/wild')['audio']['status']=='missing_original_audio_stem'
  (sound/'exact.ogg').write_bytes(b'OggS')
  z=audit(root,['0003:420:610'])
  assert next(v for v in z['queries'][0]['candidates'] if v.get('sound_stem')=='sound/exact')['audio']['status']=='ambiguous_original_audio_stem'
  (sound/'exact.ogg').unlink()
  motion.write_bytes(b'bad header')
  assert not audit(root,['0003:420:610'])['private_candidate_bake_groups']
  if sys.platform!='win32':
   motion.unlink();motion.symlink_to('/dev/null')
   try:audit(root,['0003:420:610']);raise AssertionError('linked source accepted')
   except ValueError:pass
 print('ACTION_ATTACHMENT_AUDIT_PASS exact/overlay/duplicate/wildcard/context/missing/wrong motion/link/no playback')
if __name__=='__main__':main()
