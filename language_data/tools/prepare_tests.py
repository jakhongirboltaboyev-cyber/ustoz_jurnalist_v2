from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[1]
def save(file,data): (ROOT/file).write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
rows=json.loads((ROOT/'core/lexemes.json').read_text());byword={r['old_latin']:r for r in rows}
pairtext='''kitob|китоб
xabar|хабар
axborot|ахборот
matbuot|матбуот
jurnal|журнал
tiraj|тираж
shoir|шоир
radio|радио
eʼlon|эълон
eʼtibor|эътибор
sanʼat|санъат
masʼul|масъул
qatʼiy|қатъий
sheʼr|шеър
feʼl|феъл
maʼyus|маъюс
moʻjiza|мўжиза
oʻzbek|ўзбек
gʻoz|ғоз
togʻ|тоғ
koʻngil|кўнгил
yangi|янги
dengiz|денгиз
shahar|шаҳар
choy|чой
chiroq|чироқ
Isʼhoq|Исҳоқ
Buxoro|Бухоро
Samarqand|Самарқанд
Fotima|Фотима
Nuʼmon|Нўъмон
Yangiyoʻl|Янгийўл
Sirdaryo|Сирдарё
yurak|юрак
yuragim|юрагим
huquq|ҳуқуқ
huquqim|ҳуқуқим
qishloq|қишлоқ
qishloqqacha|қишлоққача
koʻngli|кўнгли
poyezd|поезд
ekran|экран
teatr|театр
bargga|баргга
tokka|токка
metallar|металлар
saylov|сайлов
oʻquvchi|ўқувчи
achchiq|аччиқ
tong|тонг'''
# Nuʼmon (rule 32) uses Cyrillic Нуъмон, not Нўъмон: explicitly corrected below.
pairtext=pairtext.replace('Nuʼmon|Нўъмон','Nuʼmon|Нуъмон')
pairs=[]
for line in pairtext.splitlines():
 old,cyr=line.split('|');base=byword[old]
 pairs.append(dict(old_latin=old,proposed_latin=base['proposed_latin'],cyrillic=cyr,references=base['references']+[dict(source_id='law_alphabet',url='https://lex.uz/uz/docs/-112286')],status='engineering_reviewed_case; cyrillic_not_independently_lexicographically_certified',license='official-rule derivation; no GPL text copied'))
save('core/script_equivalents.json',pairs)
# Exact mapping regression, not an independent transliteration accuracy benchmark.
cases=[]
for p in pairs:
 for source,target in [('cyrillic','old_latin'),('cyrillic','proposed_latin'),('old_latin','cyrillic'),('proposed_latin','cyrillic'),('old_latin','proposed_latin'),('proposed_latin','old_latin')]:
  for style in ['native','upper']:
   a,b=p[source],p[target]
   if style=='upper':a,b=a.upper(),b.upper()
   cases.append(dict(input=a,source=source,target=target,expected=b,category='known_pair_regression',provenance=p['references']))
cases += [
 dict(input='SHahar',source='old_latin',target='proposed_latin',expected='SHahar',warning=True,category='irregular_case'),
 dict(input='Chrome, 2026!\n  шahar',source='old_latin',target='proposed_latin',expected='Chrome, 2026!\n  шahar',warning=True,category='foreign_and_mixed'),
 dict(input='🏆 SHAHAR — 15.10.2026\n\tchoy!',source='old_latin',target='proposed_latin',expected='🏆 ŞAHAR — 15.10.2026\n\tçoy!',category='punctuation_numbers_structure'),
 dict(input="Is'hoq, san'at; o'zbek!",source='old_latin',target='proposed_latin',expected='Isʼhoq, sanʼat; özbek!',category='apostrophe_variants'),
 dict(input='sher',source='old_latin',target='cyrillic',expected='sher',warning=True,category='missing_tutuq_ambiguous'),
 dict(input='Shahar',source='old_latin',target='cyrillic',expected='Шаҳар',category='title_case'),
 dict(input='ŞAHAR',source='proposed_latin',target='old_latin',expected='SHAHAR',category='uppercase_digraph'),
 dict(input='tong',source='old_latin',target='proposed_latin',expected='tong',category='ng_preserved'),
 dict(input='цирк',source='cyrillic',target='old_latin',expected='цирк',warning=True,category='ts_requires_lexicon'),
 dict(input='сентябрь',source='cyrillic',target='old_latin',expected='сентябрь',warning=True,category='soft_sign_exception'),
]
save('tests/transliteration_cases.json',cases)
correct=['kitob','xabar','axborot','matbuot','jurnal','sheʼr','sanʼat','masʼul','qatʼiy','Isʼhoq','Buxoro','Samarqand','Fotima','Nuʼmon','yuragim','huquqim','qishloqqacha','koʻngli','metallar','bargga','tokka','oʻquvchi','tong','dengiz','shahar']
typos=[('kitop','kitob'),('habar','xabar'),('ahborot','axborot'),('matbuoot','matbuot'),('jurnall','jurnal'),('sheʼrr','sheʼr'),('sanat','sanʼat'),('masul','masʼul'),('qatiy','qatʼiy'),('yurakim','yuragim'),('huqugim','huquqim'),('qishloqgacha','qishloqqacha'),('metalllar','metallar'),('barqqa','bargga'),('tokga','tokka')]
spell=[dict(input=w,expected_status='attested',category='source_present_smoke',provenance=byword[w]['references']) for w in correct]
spell += [dict(input=a,expected_status='unknown_review',expected_suggestion=b,category='synthetic_typo_not_observed_error',provenance=byword[b]['references']) for a,b in typos]
spell += [dict(input=w,expected_status='protected_unknown',category='unknown_entity_no_autocorrection') for w in ['Jahongir','Nukus','Reuters','OpenAI']]
spell += [dict(input='shaҳar',expected_status='mixed_script_review',category='mixed_script')]
save('tests/spelling_cases.json',spell)
save('core/error_examples.json',[dict(wrong=a,correct=b,type='synthetic_test_fixture',observed_real_error=False,correct_references=byword[b]['references'],auto_apply=False) for a,b in typos])
# Separate words known from official rules but deliberately not covered by core.
save('tests/coverage_holdout.json',[dict(word=w,category='official_rule_38_holdout',source='https://lex.uz/uz/docs/-1625271',expected='unknown_not_error') for w in ['qabulxona','tabriknoma','taklifnoma','bedapoya','ommabop','xushxabar','hamsuhbat','orombaxsh','kamquvvat','bugʻdoyrang','umumxalq','sovuqmijoz','devsifat','suvtalab']])
print(len(pairs),len(cases),len(spell))
