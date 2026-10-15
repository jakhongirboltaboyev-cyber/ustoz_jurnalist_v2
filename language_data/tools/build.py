"""Reproducible, offline build. Uses only stdlib. Large GPL pools never enter core."""
from pathlib import Path
import re,json,unicodedata,hashlib,sqlite3,html
ROOT=Path(__file__).resolve().parents[1]
def save(path,obj): (ROOT/path).write_text(json.dumps(obj,ensure_ascii=False,indent=2)+'\n')
def canonical(s):
 s=unicodedata.normalize('NFC',s)
 s=re.sub(r"([oOgG])['‘’`ʻʼ]",lambda m:m[1]+'ʻ',s)
 return re.sub(r"(?<![oOgG])(?<=[A-Za-z])['‘’`ʻ](?=[A-Za-z])",'ʼ',s)
raw=(ROOT/'research/law_orthography.html').read_text()
segments=[(id,html.unescape(re.sub('<[^>]+>','',part)).strip()) for id,part in re.findall(r'<div[^>]*name="(-\d+)"[^>]*>(.*?)</div>',raw,re.S)]
# Selected explicit examples only, not all prose tokens and never corpus frequencies.
groups={
1:'aka alanga aloqa ogʻa sentabr noyabr bahor zamon savol gavda vasvasa vaqt vahm',
2:'ona omon quyosh fido baho xola lotin mukofot mahorat boks poyezd tonna talon agronom mikrofon direktor termos',
3:'ish iz qil xirmon ilhom ikki ixtisos shoyi tulki volida piramida bilan biroq sira qishloq chiroq oʻtin oʻrik boʻlim',
4:'uy kun buzoq buloq Buxoro butun uchuq usul yulduz mafkura koʻzgu uyqu aluminiy yubiley qovun sovun tovush yovuz qirgʻovul chirmovuq',
5:'oʻt oʻq oʻzbek oʻsimlik doʻppi boʻtakoʻz semizoʻt gulkoʻrpa nooʻrin',
6:'ekin esla evara ekran eksport kel zehn kecha behi telefon teatr poyezd atelye eʼlon neʼmat sheʼr',
7:'material milliard radiator tabiat shariat biologiya million stadion radio mozaika ukrain said maishat doim shoir oila teatr okean laureat aerostat poema manfaat kauchuk aorta saodat burjua shuaro inshoot sanoat vakuum muammo matbuot tabiiy rioya',
8:'bobo bahor bir majbur zarb kitob yuzlab kelib qibla tobla',
9:'paxta pichoq opa tepa tup yop',
10:'ov suv kuyov ovoz savol volida vatan avtobus avtomat',
11:'fan feʼl futbol fizika asfalt juft insof isrof fasl fayz Fotima fursat',
12:'moy muborak tomon ilhom',
13:'dala odat bunyod modda jiddiy obod savod marvarid zavod pud sud badqovoq badxoʻr',
14:'tong tun butun oʻtin oʻt kut',
15:'zar zamon toza oʻzbek yoz gʻoz iztirob izquvar boʻzchi tuzsiz',
16:'sogʻ somon oson asos olmos',
17:'shahar shisha shodlik ishq pishiq bosh tosh Isʼhoq asʼhob',
18:'jon jahon jiyda tijorat rivoj vaj jurnal projektor gijda ajdar garaj tiraj',
19:'choy chevar chiroyli chaman achchiq uchun bichiqchi kuch kech',
20:'rahmat rohat orom doira bor diyor',
21:'lola loyiq laʼl iloj mahal',
22:'non nomus ona tana bilan tomon shanba yonbosh jonbozlik yonma-yon koʻrinmaslik',
23:'gul goʻzal ega gugurt teg eg',
24:'koʻl koʻylak uka moki tok bilak',
25:'yoʻl yigit yetti yaxshi yoz yulduz tuya dunyo tayyor soy tuy',
26:'yangi koʻngil dengiz singil keling bordingiz tong ming teng',
27:'qizil qimiz qirq haqiqiy aql',
28:'gʻoz bagʻir togʻ',
29:'xabar xoʻroz xohish xushnud baxt axborot mix',
30:'hosil hamma bahor isloh nikoh',
31:'baland Samarqand poyezd doʻst past artist gʻisht metall kilogramm kilovatt kongress metallar kilogrammi',
32:'aʼlo baʼzan maʼyus taʼzim raʼy taʼb eʼlon eʼtibor eʼtiqod meʼmor neʼmat sheʼr feʼl Nuʼmon shuʼla moʻjiza moʻtadil moʻtabar inʼom sanʼat qatʼiy masʼul',
33:'sayla saylov sina sinov aya ayovsiz soʻra soʻroq boʻya boʻyoq oʻyna oʻynoqi oʻqi oʻquvchi qazi qazuvchi sovi sovuq ogʻri ogʻriq qavi qaviq ol oluv yoz yozuv uz uzuq yut yutuq',
34:'tilak tilaging yurak yuragim kubok kubogi bek begi tayoq tayogʻi qoshiq qoshigʻi yaxshiroq yaxshirogʻi yoʻq yoʻgʻi ishtirok ishtiroki ocherk ocherki erk erki huquq huquqim ravnaq ravnaqi yuq yuqi',
35:'oʻrin qorin burun oʻgʻil boʻyin koʻngil qayir ayir ikki olti yetti oʻrnim qorni burning oʻgʻling koʻngli yarim yarmi qayril ulugʻ ulgʻay sariq sargʻay ikkov ikkala yettov unda bunday shunda oʻshancha buningiz oʻshanisi bobom bobong bobosi bobomiz bobongiz bobolari orzum orzung orzusi orzumiz orzungiz parvo obroʻ mavqe mavzu avzo parvoyim parvoying parvoyimiz parvoyingiz obroʻyim obroʻying obroʻyimiz obroʻyingiz avzoyi mavzusi dohiysi meni mening meniki seni sening seniki',
36:'darvozabon masxaraboz amakivachcha xolavachcha ishda misdan ketdi kelmabdi',
37:'chirilla taqilla shovulla lovulla gurulla quvdir egdir kuldir yondir oʻtkazdir tomizdir tiktir kestir uyaltir chaqirtir tokka yoʻlakkacha koʻnikkach zerikkuncha toʻkkani kechikkudek bukkan ekkin kichikkina chopiqqa qishloqqacha yoqqach chiqquncha chiniqqani qoʻrqqudek achchiqqina bargga pedagogga bugʻga sogʻga ogʻgan sigʻguncha',
47:'Yangiyoʻl Toʻrtkoʻl Mirzachoʻl Sirdaryo Kosonsoy Yangiobod Xalqobod',
48:'kinoteatr radiostansiya fotoapparat elektrotexnika telekoʻrsatuv yarimavtomat bayramoldi suvosti',
}
# Rule numbers are tracked from their headings; examples must occur inside that rule.
byrule={}; current=None
for id,text in segments:
 m=re.match(r'^(\d+)\.',text)
 if m and 1<=int(m[1])<=82:current=int(m[1])
 if current is not None:byrule.setdefault(current,[]).append((id,text))
words={};rejected=[];requests=0
for rule,text in groups.items():
 for word in text.split():
  requests+=1
  evidence=[(id,t) for id,t in byrule.get(rule,[]) if re.search(r'(?<![\wʻʼ])'+re.escape(word)+r'(?![\wʻʼ])',t)]
  if not evidence:rejected.append({'word':word,'rule':rule,'reason':'not_found_in_expected_official_rule'});continue
  key=canonical(word)
  ref={'source_id':'law_orthography','rule':rule,'url':'https://lex.uz/uz/docs/-1625271#'+evidence[0][0]}
  if key not in words:words[key]={'id':f'lex-{len(words)+1:04d}','old_latin':key,'kind':'proper_name' if word[0].isupper() else 'attested_form','status':'official_explicit_example','references':[],'normalization':'NFC; U+02BB letter modifier; U+02BC tutuq; engineering policy, not mandatory legal Unicode'}
  words[key]['references'].append(ref)
# New alphabet is a proposal profile: derived forms, not newly approved orthography.
def proposed(word):
 for a,b in [('Oʻ','Ö'),('oʻ','ö'),('Gʻ','Ğ'),('gʻ','ğ'),('SH','Ş'),('Sh','Ş'),('sh','ş'),('CH','Ç'),('Ch','Ç'),('ch','ç')]:word=word.replace(a,b)
 return word
for row in words.values():row['proposed_latin']=proposed(row['old_latin']);row['proposed_status']='derived_under_proposal_not_officially_validated'
save('core/lexemes.json',list(words.values()));save('quarantine/official_examples_rejected.json',rejected)
# Limited exact morphology examples; never blanket strip suffixes.
rules=[
 ('vowel_a_o',33,'sayla','saylov','v','a→o'),('vowel_i_u',33,'oʻqi','oʻquvchi','v+chi','i→u'),
 ('possessive_k_g',34,'yurak','yuragim','im','k→g'),('possessive_q_gh',34,'tayoq','tayogʻi','i','q→gʻ'),
 ('possessive_exception',34,'huquq','huquqim','im','no consonant change'),('vowel_loss',35,'koʻngil','koʻngli','i','delete i'),
 ('pronoun_n_insertion',35,'bu','bunday','day','insert n'),('pronoun_n_overlap',35,'men','mening','ning','merge n'),
 ('dative_k',37,'tok','tokka','ga','g→k'),('dative_q',37,'qishloq','qishloqqacha','gacha','g→q')]
save('core/morphology.json',[dict(id=id,source_id='law_orthography',rule=rule,base=base,form=form,suffix=suffix,change=change,scope='exact_example_only; no productive generation until POS and exception validation',form_in_core=form in words) for id,rule,base,form,suffix,change in rules])
# Audit GPL dictionaries without pretending repository license proves lexicographic accuracy.
audits={}
for filename in ['uz_UZ.dic','uz_UZ_Cyrl.dic']:
 path=ROOT/'upstream/uz-hunspell'/filename;lines=path.read_text(encoding='utf-8-sig').splitlines(); declared=int(lines[0]);accepted={};invalid=[];duplicates=0
 for n,line in enumerate(lines[1:],2):
  lexical=line.split('\t')[0].split(' ',1)[0]; word,sep,flags=lexical.partition('/'); key=canonical(word)
  reason=None
  if not key or any(c.isdigit() or unicodedata.category(c).startswith('C') for c in key):reason='empty_digit_or_control'
  elif filename=='uz_UZ.dic' and re.search('[А-Яа-яЎўҚқҒғҲҳ]',key):reason='cyrillic_in_latin'
  elif filename.endswith('Cyrl.dic') and re.search('[A-Za-z]',key):reason='latin_in_cyrillic'
  elif not all(c.isalpha() or c in "-ʻʼ'‘’" for c in key):reason='unsupported_character'
  if reason:invalid.append(dict(line=n,raw=line,reason=reason));continue
  if key in accepted:duplicates+=1
  accepted.setdefault(key,[]).append(dict(line=n,flags=flags,raw_word=word))
 pack=dict(source_id='u2b3k/uz-hunspell',license='GPL-3.0',status='candidate_optional_pack_not_core; origin and spellings require further review',words=accepted)
 save('quarantine/'+filename+'.candidates.json',pack);save('quarantine/'+filename+'.issues.json',invalid)
 audits[filename]=dict(declared=declared,actual_lines=len(lines)-1,unique_candidates=len(accepted),rejected=len(invalid),duplicates=duplicates,header_matches=declared==len(lines)-1)
 for row in words.values():row.setdefault('crosscheck',{})[filename]=row['old_latin'] in accepted if filename=='uz_UZ.dic' else None
save('core/lexemes.json',list(words.values()))
lexc=(ROOT/'upstream/apertium-uzb/apertium-uzb.uzb.lexc').read_text()
audits['apertium']=dict(lines=len(lexc.splitlines()),continuation_lexicons=len(re.findall(r'^LEXICON ',lexc,re.M)),note='transducer source retained; not flattened as a correct-word list')
save('reports/build_metrics.json',dict(core_unique=len(words),selection_requests=requests,selection_rejected=len(rejected),selection_duplicate_attestations=requests-len(rejected)-len(words),source_presence_verified=len(words),expert_reviewed=0,corpus_words_promoted=0,morphology_exact_examples=len(rules),upstream_audit=audits))
# SQLite is a small portable read-only runtime candidate, not wired to Flutter.
dbpath=ROOT/'core/uzbek_seed.sqlite'; db=sqlite3.connect(dbpath)
with db:
 db.executescript('DROP TABLE IF EXISTS lexemes; DROP TABLE IF EXISTS metadata; CREATE TABLE lexemes(id TEXT PRIMARY KEY,old_latin TEXT UNIQUE,proposed_latin TEXT,kind TEXT,status TEXT,provenance_json TEXT); CREATE TABLE metadata(key TEXT PRIMARY KEY,value TEXT);')
 db.executemany('INSERT INTO lexemes VALUES(?,?,?,?,?,?)',[(r['id'],r['old_latin'],r['proposed_latin'],r['kind'],r['status'],json.dumps(r['references'],ensure_ascii=False)) for r in words.values()]);db.execute('INSERT INTO metadata VALUES(?,?)',('version','0.1.0-research'))
db.close()
print(json.dumps(json.loads((ROOT/'reports/build_metrics.json').read_text()),ensure_ascii=False,indent=2))
