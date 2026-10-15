"""Offline regression + coverage audit; reports are not product accuracy claims."""
from pathlib import Path
import json,hashlib,sqlite3,re
from reference import transliterate,spell,ROOT
from normalize import canonical

def read(p):return json.loads((ROOT/p).read_text())
trans=read('tests/transliteration_cases.json'); sp=read('tests/spelling_cases.json');fail=[];suggest_hits=0;typos=0
for i,c in enumerate(trans):
 r=transliterate(c['input'],c['source'],c['target'])
 if r['text']!=c['expected'] or (c.get('warning') and not r['warnings']):fail.append(dict(suite='transliteration',case=i,case_data=c,actual=r))
for i,c in enumerate(sp):
 r=spell(c['input'])
 if r['status']!=c['expected_status']:fail.append(dict(suite='spelling',case=i,case_data=c,actual=r))
 if 'expected_suggestion' in c:
  typos+=1;suggest_hits+=c['expected_suggestion'].casefold() in r['suggestions']
coverage=read('tests/coverage_holdout.json'); covered=sum(spell(c['word'])['status']=='attested' for c in coverage)
# Check official holdout spellings against fetched source, not corpus frequency.
raw=(ROOT/'research/law_orthography.html').read_text();coverage_present=sum(c['word'] in raw for c in coverage)
rows=read('core/lexemes.json');new_tokens=[r['proposed_latin'] for r in rows];collisions=len(new_tokens)-len(set(new_tokens)); changed=sum(r['old_latin']!=r['proposed_latin'] for r in rows)
# Round trip validates proposal tables only and preserves the declared canonical form.
roundtrip=sum(transliterate(transliterate(r['old_latin'],'old_latin','proposed_latin')['text'],'proposed_latin','old_latin')['text']==r['old_latin'] for r in rows)
manifest=read('research/download_manifest.json');hash_fail=[]
for f in manifest:
 if 'sha256' in f and hashlib.sha256((ROOT/f['path']).read_bytes()).hexdigest()!=f['sha256']:hash_fail.append(f['path'])
db=sqlite3.connect('file:'+str(ROOT/'core/uzbek_seed.sqlite')+'?mode=ro',uri=True);integrity=db.execute('PRAGMA integrity_check').fetchone()[0];dbcount=db.execute('SELECT COUNT(*) FROM lexemes').fetchone()[0];db.close()
results=dict(transliteration_regression_cases=len(trans),transliteration_failures=sum(f['suite']=='transliteration' for f in fail),spelling_regression_cases=len(sp),spelling_status_failures=sum(f['suite']=='spelling' for f in fail),synthetic_typo_top3_hits=suggest_hits,synthetic_typo_total=typos,synthetic_typo_top3_rate=suggest_hits/typos,holdout_correct_words=len(coverage),holdout_source_verified=coverage_present,holdout_covered=covered,holdout_coverage=covered/len(coverage),proposal_forms_changed=changed,proposal_collisions=collisions,proposal_roundtrip=roundtrip,proposal_roundtrip_total=len(rows),sqlite_integrity=integrity,sqlite_rows=dbcount,download_hash_failures=hash_fail,failures=fail,warning='Engineering regression and small synthetic fixtures, not unbiased linguistic accuracy; independent expert reviewed words=0')
(ROOT/'reports/quality_metrics.json').write_text(json.dumps(results,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({k:v for k,v in results.items() if k!='failures'},ensure_ascii=False,indent=2))
if fail:print('FAILURES',json.dumps(fail[:5],ensure_ascii=False))
