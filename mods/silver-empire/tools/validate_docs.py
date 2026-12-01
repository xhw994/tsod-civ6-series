"""Check local links, frozen arithmetic, naming uniqueness and quote evidence. Reads only; prints the result."""
from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[1]
D=ROOT/'docs'

def run():
    files=sorted(D.glob('*.md'))+sorted((D/'research').glob('*.md'))
    links=0
    broken=[]
    for p in files:
        text=p.read_text(encoding='utf-8-sig')
        assert chr(0xFFFD) not in text,(p.name,'invalid replacement character')
        prose=re.sub(r'`[^`\n]*`','',re.sub(r'```.*?```','',text,flags=re.S))
        for match in re.findall(r'\]\((<[^>]*>|[^()\s]*(?:\([^()]*\))?[^()]*)\)',prose):
            target=match.strip('<>').split('#')[0]
            if not target or target.startswith(('https:','http:')): continue
            # art/ and models/ are ignored by Git and exist only on the Windows workstation.
            local_only=target.startswith(('../art/','../models/'))
            if not local_only and not (p.parent/target).exists():
                broken.append((p.name,target))
            links+=1
    assert not broken,broken
    b=json.loads((D/'balance-results.json').read_text(encoding='utf-8'))
    f=json.loads((D/'diplomacy-results.json').read_text(encoding='utf-8'))
    n=json.loads((D/'names-pool.json').read_text(encoding='utf-8'))
    q=json.loads((D/'dialogue-source-check.json').read_text(encoding='utf-8'))
    assert b['version']==f['version']=='0.4'
    assert [next(r['production'] for r in s['rows'] if r['civ']=='silver') for s in b['scenarios']]==[16,30,58]
    assert b['production_variant']['production']==61
    assert [r['white_favor'] for r in f['scenarios']]==[5,11,20,24,32]
    assert all(r['partner_bonus']==0 for r in f['scenarios'])
    for r in b['tourism']+b['sensitivity']:
        assert r['silver_total']==3*r['woods']*max(r['appeal'],0)+4*r['parks']*r['appeal']+6*r['towers']
    for r in b['empire']:
        assert r['silver_total']==r['extra_preserve']+r['parks']+r['tower_tourism']
    assert f['dvp_required']==20 and f['oath_ring']['dvp']==2
    assert len(n['cities'])==len({r['name'] for r in n['cities']})==51
    assert len({r['proposed_loc'] for r in n['cities']})==51
    assert q['draft_count']==31 and len(q['verified_fragments'])==21
    import sys
    sys.path[:0] = [str(p / "tools") for p in ROOT.parents if (p / "AGENTS.md").is_file()][:1]
    import paths
    ref=paths.library()/'小说'
    books={}
    for fragment in q['verified_fragments']:
        volume=fragment['volume']
        if volume not in books:
            books[volume]=next(ref.glob(f'{volume}-*.txt')).read_text(encoding='utf-8-sig').splitlines()
        assert fragment['quote'] in books[volume][fragment['line']-1],fragment['id']
    visual_checks=[(5,2349,'留着金色长发、头戴精美白金饰环'),
                   (5,3156,'白金色的眼瞳'),
                   (4,13945,'灰发披肩的雯娜·白芷'),
                   (4,7126,'如孩童般矮小的女性灰精灵')]
    for volume,line,fragment in visual_checks:
        if volume not in books:
            books[volume]=next(ref.glob(f'{volume}-*.txt')).read_text(encoding='utf-8-sig').splitlines()
        assert fragment in books[volume][line-1],(volume,line,fragment)
    master=(D/'master-plan.md').read_text(encoding='utf-8')
    assert '用户取消领袖配音、单位语音与TTS' in master
    assert '唤醒群星圣殿' not in master  # replaced by the refit project on 2026-10-28
    out=dict(status='passed',scope='documentation/arithmetic/quote-source only; no game test',
             documents=len(files),local_links=links,unique_city_candidates=51,
             verified_quote_fragments=21,adapted_diplomacy_lines=31,oath_ring_dvp=2,
             queen_appearance_fragments_checked=len(visual_checks))
    print(json.dumps(out,ensure_ascii=False))

if __name__=='__main__': run()
