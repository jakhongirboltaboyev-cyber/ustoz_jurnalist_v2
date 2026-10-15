"""Download pinned research inputs with certificate verification. No upstream code is executed."""
import pathlib,urllib.request,ssl,json,hashlib
try:
 import certifi
 context=ssl.create_default_context(cafile=certifi.where())
except ImportError:
 context=ssl.create_default_context()
ROOT=pathlib.Path(__file__).resolve().parents[1]
records=[]
def fetch(url,path,source,license):
 target=ROOT/path;target.parent.mkdir(parents=True,exist_ok=True)
 try:
  data=urllib.request.urlopen(url,context=context,timeout=60).read();target.write_bytes(data)
  records.append(dict(source_id=source,url=url,path=str(path),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),license=license,retrieved='2026-10-15'))
  print(path,len(data))
 except Exception as e:
  records.append(dict(source_id=source,url=url,path=str(path),error=str(e)));print('FAILED',url,str(e))
for repo,files in [('u2b3k/uz-hunspell',['LICENSE','README.md','uz_UZ.dic','uz_UZ.aff','uz_UZ_Cyrl.dic','uz_UZ_Cyrl.aff','affixes.txt']),('apertium/apertium-uzb',['COPYING','AUTHORS','README','apertium-uzb.uzb.lexc','apertium-uzb.uzb.twol','dev/ortho/lat-cyr.lexc'])]:
 meta=json.loads((ROOT/'research'/(repo.replace('/','__')+'.json')).read_text())
 for file in files:
  fetch('https://raw.githubusercontent.com/'+repo+'/'+meta['commit']+'/'+file,pathlib.Path('upstream')/repo.split('/')[-1]/file,repo,'GPL-3.0; retain upstream notices')
for id,url in [('law_alphabet','https://lex.uz/uz/docs/-112286'),('law_orthography','https://lex.uz/uz/docs/-1625271'),('law_copyright','https://lex.uz/uz/docs/-1022944')]:
 fetch(url,pathlib.Path('research')/(id+'.html'),id,'Official document; copyright law article 8 exception; website layout excluded')
(ROOT/'research/download_manifest.json').write_text(json.dumps(records,ensure_ascii=False,indent=2))
