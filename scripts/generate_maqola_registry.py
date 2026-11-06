"""Build typed lesson/game metadata from the supplied ZIP, without new prose."""
from pathlib import Path
import json, hashlib, re, sys
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'assets/maqola'
def generate():
    manifest=json.loads((BASE/'manifest.json').read_text())
    for name,digest in manifest.items():
        path=BASE/name
        assert not Path(name).is_absolute() and '..' not in Path(name).parts
        assert hashlib.sha256(path.read_bytes()).hexdigest()==digest, name
    articles=sorted((BASE/'darslar').glob('*.md'))
    assert len(articles)==8
    def q(s):return json.dumps(s,ensure_ascii=False).replace('$',r'\$')
    rows=[]
    for i,path in enumerate(articles,1):
        assert path.name.startswith(f'{i:02d}_')
        title=path.read_text().splitlines()[0].removeprefix(f'# {i}-dars. ')
        rows.append('  MaqolaLesson(order: %s, slug: %s, title: %s, asset: %s, video: %s),' % (i,q(path.stem),q(title),q('assets/maqola/darslar/'+path.name),q('https://youtu.be/evM0RnNDhVY') if i==1 else 'null'))
    game=(BASE/'darslar/03_lid_oyin.md').read_text()
    sections=re.split(r'^### \d-bosqich: ',game,flags=re.M)[1:]
    assert len(sections)==3
    stages=[]
    for section in sections:
        title=section.splitlines()[0]
        situation=re.search(r'\*\*Vaziyat:\*\* (.+)',section).group(1)
        choices=re.findall(r'^- ([ABC])\. (.+)$',section,re.M)
        assert [c[0] for c in choices]==list('ABC')
        expected=[i for i,c in enumerate(choices) if '[Kutilgan javob]' in c[1] or '[Ushbu o‘yinda kutilgan javob]' in c[1]]
        assert len(expected)==1
        options=[re.sub(r' \*\*\[.*?\]\*\*$','',c[1]) for c in choices]
        explanation=re.search(r'\*\*Izoh:\*\* (.+)',section).group(1)
        stages.append('  LeadStage(title: %s, situation: %s, options: [%s], expected: %s, explanation: %s),'%(q(title),q(situation),', '.join(q(c) for c in options),expected[0],q(explanation)))
    return "// Generated from the supplied Maqola ZIP. Do not edit.\npart of 'model.dart';\n\nconst maqolaLessons = <MaqolaLesson>[\n"+'\n'.join(rows)+"\n];\n\nconst leadStages = <LeadStage>[\n"+'\n'.join(stages)+'\n];\n'
if __name__=='__main__':
    out=ROOT/'lib/features/maqola/registry.g.dart';text=generate()
    if '--check' in sys.argv:
        assert out.read_text()==text, 'Run scripts/generate_maqola_registry.py'
        print('Eight lessons and three source-backed game stages verified')
    else:out.write_text(text)
