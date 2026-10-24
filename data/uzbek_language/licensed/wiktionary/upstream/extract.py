import json,re,collections,hashlib,urllib.parse,pathlib
p=pathlib.Path(__file__).parent
bad={'misspelling','archaic','obsolete','dialectal','colloquial','nonstandard','alternative','abbreviation','historical','rare','dated','error-unknown-tag','no-gloss'}
excluded_pos={'character','suffix','prefix','phrase','prep_phrase','unknown'}
accepted=[];review=[];pairs=[];counts={}
for file,edition in [('kaikki-uzbek.jsonl','en'),('kaikki-ru-uzbek.jsonl','ru')]:
 f=p/file
 if not f.exists():continue
 try:rows=[json.loads(x) for x in f.open() if x.strip()]
 except json.JSONDecodeError:continue
 counts[file]={'rows':len(rows),'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'bytes':f.stat().st_size}
 for r in rows:
  if r.get('lang_code')!='uz':continue
  w=r['word'];pos=r.get('pos','unknown');senses=r.get('senses',[])
  record={'word':w,'pos':pos,'source':edition+'wiktionary','url':'https://'+edition+'.wiktionary.org/wiki/'+urllib.parse.quote(w,safe='')+'#'+('Uzbek' if edition=='en' else 'Узбекский'),'sense_ids':[s['id'] for s in senses if 'id'in s]}
  allowed=re.fullmatch(r"[A-Za-zА-Яа-яЁёЎўҒғҚқҲҳʻʼ‘’ʼ'`]+",w) is not None
  reasons=[]
  if not allowed:reasons.append('not_single_standard_script_token')
  if pos in excluded_pos:reasons.append('excluded_pos')
  good=[s for s in senses if not bad.intersection(s.get('tags',[]))]
  if not good:reasons.append('all_senses_marked_for_review')
  if reasons:record['reasons']=reasons;review.append(record);continue
  record['proper_name']=pos=='name' or any('proper-noun' in sense.get('tags',[]) for sense in good)
  record['is_inflection']=any(sense.get('form_of') or {'form-of','inflection-of'}.intersection(sense.get('tags',[])) for sense in good)
  record['has_inflection_sense']=record['is_inflection']
  accepted.append(record)
  if edition=='en':
   if re.search('[А-Яа-яЎўҒғҚқҲҳ]',w):
    for s in good:
     if 'Cyrillic'in s.get('tags',[]):
      for alt in s.get('alt_of',[]):pairs.append({'cyrillic':w,'latin':alt['word'],'url':record['url']})
   else:
    for form in r.get('forms',[]):
     if 'Cyrillic'in form.get('tags',[]):pairs.append({'cyrillic':form['form'],'latin':w,'url':record['url']})
for name,data in [('headwords.json',accepted),('review.json',review),('script_pairs.json',pairs),('metadata.json',counts)]:
 (p/name).write_text(json.dumps(data,ensure_ascii=False,indent=2))
print('counts',counts,'accepted',len(accepted),'unique',len({x['word']for x in accepted}),'review',len(review),'pairs',len(pairs),'pos',collections.Counter(x['pos']for x in accepted))
