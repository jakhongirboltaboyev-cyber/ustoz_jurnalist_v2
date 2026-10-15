"""Conservative data-validation reference. Not a production spellchecker or transliterator."""
from pathlib import Path
import json,re,unicodedata,difflib
from normalize import canonical
ROOT=Path(__file__).resolve().parents[1]
TOKEN=re.compile(r"[^\W\d_]+(?:[ʻʼ'‘’`][^\W\d_]+)*",re.UNICODE)
def load():return json.loads((ROOT/'core/lexemes.json').read_text())
def casing(value,original):
 if original.isupper():return value.upper()
 if original[0].isupper() and original[1:].islower():return value[0].upper()+value[1:]
 if original.islower():return value.lower()
 return None

def transliterate(text,source,target):
 pairs=json.loads((ROOT/'core/script_equivalents.json').read_text());rows=load()
 fields={'old_latin':'old_latin','proposed_latin':'proposed_latin','cyrillic':'cyrillic'}
 if source not in fields or target not in fields or source==target:raise ValueError('Choose distinct supported script profiles')
 lookup={}
 for row in rows+pairs:
  if source in row and target in row:
   lookup[canonical(row[source]).casefold() if source=='old_latin' else unicodedata.normalize('NFC',row[source]).casefold()]=row[target]
 warnings=[]
 def replace(m):
  word=m[0];key=canonical(word).casefold() if source=='old_latin' else unicodedata.normalize('NFC',word).casefold()
  mixed=bool(re.search('[A-Za-zÖöĞğŞşÇç]',word) and re.search('[А-Яа-яЎўҚқҒғҲҳ]',word))
  value=lookup.get(key)
  converted=casing(value,word) if value and not mixed else None
  if converted is None:
   warnings.append(dict(token=word,start=m.start(),end=m.end(),reason='mixed_script' if mixed else 'unknown_or_ambiguous_or_case; preserved',utf16_start=len(text[:m.start()].encode('utf-16-le'))//2))
   return word
  return converted
 return dict(text=TOKEN.sub(replace,text),warnings=warnings,profile_status='proposed_latin not confirmed effective law',scope='exact_known_tokens_only')

def spell(word):
 key=canonical(word);words={canonical(r['old_latin']).casefold():r for r in load()}
 if key.casefold() in words:return dict(status='attested',suggestions=[])
 if re.search('[А-Яа-яЎўҚқҒғҲҳ]',word) and re.search('[A-Za-z]',word):return dict(status='mixed_script_review',suggestions=[])
 if word[:1].isupper():return dict(status='protected_unknown',suggestions=[])
 possible=difflib.get_close_matches(key.casefold(),list(words),n=3,cutoff=.65)
 return dict(status='unknown_review',suggestions=possible,auto_apply=False)
