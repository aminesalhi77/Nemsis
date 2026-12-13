#!/usr/bin/env python3
"""Summarize locally supplied MGG Animator data; never copies reference assets.

Example: python Scripts/Tools/analyze_reference_anims.py --reference .cache/mgg-animator-reference --output docs/ANIMATION_MASTERCLASS.md
Counts describe XML structure, not the original game's engine or visual quality.
"""
from __future__ import annotations
import argparse
from collections import Counter, defaultdict
from pathlib import Path
import statistics
import xml.etree.ElementTree as ET

KINDS = {'stand', 'hit', 'attack1', 'attack1p', 'attack2', 'attack2p'}

def number(el, attr, default=0):
    try: return max(0, int(float(el.get(attr, default))))
    except (TypeError, ValueError): return default

def summarize(values):
    if not values: return 'not available'
    values = sorted(values)
    def p(q): return values[round((len(values)-1)*q)]
    return f'{statistics.median(values):g} (p10 {p(.1):g}, p90 {p(.9):g}; min {values[0]:g}, max {values[-1]:g})'

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--reference',type=Path,required=True)
    ap.add_argument('--output',type=Path,required=True)
    args=ap.parse_args(); root=args.reference/'data'/'mutants'
    if not root.is_dir(): ap.error(f'missing data/mutants: {root}')
    folders=sorted(p for p in root.iterdir() if p.is_dir())
    stats=defaultdict(lambda: defaultdict(list)); errors=[]; total=Counter(); clocks=Counter(); tags=Counter(); fx=Counter()
    for folder in folders:
        for file in sorted(folder.glob('*.xml')):
            if file.stem.startswith('fx'): continue
            kind=file.stem
            try: el=ET.parse(file).getroot()
            except ET.ParseError as e: errors.append(f'{file}: {e}'); continue
            if el.tag!='Sprite': errors.append(f'{file}: root is {el.tag}'); continue
            total[kind]+=1; frames=el.findall('./Frame'); repeat=sum(1+number(f,'rep') for f in frames)
            fps_factor=number(el,'framerate',1); ticks=sum((1+number(f,'rep'))*(fps_factor+number(f,'delay')) for f in frames)
            stats[kind]['frames'].append(repeat or 1)
            if repeat and fps_factor: stats[kind]['ticks'].append(ticks)
            stats[kind]['composites'].append(len(el.findall('.//Composite')))
            gaps=[]
            for comp in el.iter('Composite'):
                positions=sorted(number(k,'frame') for k in comp.findall('./Key'))
                gaps.extend(b-a for a,b in zip(positions,positions[1:]) if b>a)
            if gaps: stats[kind]['key_gaps'].append(statistics.median(gaps))
            allsprites=list(el.iter('Sprite')); stats[kind]['sprites'].append(len(allsprites))
            swap=False
            for sprite in allsprites:
                signatures=[]
                for f in sprite.findall('./Frame'):
                    signatures.append(tuple((im.get('srcX'),im.get('srcY'),im.get('width'),im.get('height')) for im in f.findall('./Image')))
                if len(set(signatures))>1: swap=True;break
            if swap: stats[kind]['swap'].append(1)
            blur=any(t.get('key') in ('blurX','blurY') for t in el.iter('Tag'))
            if blur: stats[kind]['blur'].append(1)
            for t in el.iter('Tag'):
                if t.get('key') in ('blurX','blurY'): tags[t.get('key')]+=1
            for sprite in allsprites:
                for key in ('autoLoop','rndDelay','minDelay','loopFrame'):
                    if sprite.get(key) is not None: clocks[key]+=1
        for file in folder.glob('fx*.xml'):
            try:
                text=file.read_text(encoding='utf-8-sig'); import re
                doc=ET.fromstring('<root>'+re.sub(r'<\?xml[^?]*\?>','',text)+'</root>')
                for e in doc.iter('FX'): fx[e.get('type','(unspecified)')]+=1
            except (ET.ParseError, UnicodeError) as e: errors.append(f'{file}: {e}')
    rows=['# Animation Masterclass: measured reference and Nemsis design', '',
      '## Scope and limits',f'Scanned **{len(folders)} specimen directories** from a locally supplied MGG Animator checkout. The counts below describe its data and fan viewer, not verified rules of the original game. An automated structure scan is **not** a visual review of every animation. Death is generated separately by the viewer, not inferred from a nonexistent death.xml. No source art, audio or reference data is included.', '',
      'Root frame counts include `rep` expansions; nominal ticks sum `(framerate + delay) * (rep + 1)` at the viewer’s 30 ticks/second. These are structural estimates: loop settings, random delays, playback speed and nested timelines can affect actual duration. Per-file median key gap is measured between adjacent distinct keyed frames within composites; it is not an easing curve. A sprite-swap flag means a nested Sprite has distinct frame image-rectangle lists; it does **not** prove a head or weapon swapped. Blur means at least one blurX/blurY tag anywhere in the tree; it does **not** imply a distinct weapon-blur image.', '',
      '| Clip | Files | Root frames median (p10–p90) | Nominal viewer ticks median (p10–p90) | Nested composites median (p10–p90) | Per-file median key gap | Files with sprite-frame image changes | Files with blur tags |', '|---|---:|---|---|---|---|---:|---:|']
    for k in ('stand','attack1','attack1p','attack2','attack2p','hit', *sorted(set(total) - KINDS)):
        s=stats[k];n=total[k];rows.append(f'| {k} | {n} | {summarize(s["frames"])} | {summarize(s["ticks"])} | {summarize(s["composites"])} | {summarize(s["key_gaps"])} | {len(s["swap"])}/{n} | {len(s["blur"])}/{n} |')
    rows += ['',f'Effect type elements in parsed `fx*.xml` fragments: {", ".join(f"{k}: {v}" for k,v in fx.most_common())}.',f'Nested sprite attributes found: {", ".join(f"{k}: {v}" for k,v in clocks.most_common())}. Blur tags: {dict(tags)}.',f'Parse errors: {len(errors)}.' , '',
      '## Viewer techniques, not universal artistic rules',
      '- **Stand:** nested sprites can have their own frame clocks, keyframes, loops, delays and optional random delay. Composite layers interpolate translation, rotation, scale, alpha and color; visibility and frame image selection are discrete. Different specimens use different arrangements.',
      '- **Attack:** root frame tags can mark start, arrival, impact and return. The viewer may apply transport and separately configured effects; impact labels do not establish actual gameplay damage or a universal number of hits. Some trees contain blur tags. Do not assume blur is an independent weapon texture.',
      '- **Hurt:** hit clips are separately listed; their distributions are above. The data does not establish a universal pose or expression swap. A visual/art review is needed to identify head layers.',
      '- **Death:** the viewer has a separate death effect manager; Nemsis retains its shared grey-ash defeat. Its exact original-game implementation is not established.',
      '- **Timing:** the inspected viewer interpolates keyed composites linearly; frame holds, nested clocks, start/end behavior and configured frame delays matter. Its render code interprets frame blur using multiple offset renders; this differs from a temporal ghosting shader.', '',
      '## Nemsis implementation principles',
      'Preserve authored contact timing, attachment hierarchy, explicit presentation-only effects and the shared defeat. Add opt-in effect layers rather than assuming every fighter has a weapon or alternate expression. Use original artwork, not reference assets. No visual quality, runtime or parity claim is established by this analysis; review animation, clipping, blend, mirroring and performance on PC.', '',
      'The new batched impact stamp is contact-clocked. Equipment-authored clips can draw a sampled Line2D socket trail and a slash stamp. Melee/leap cutout rigs can show a brief shader-smoothed duplicate in the three frames before impact when sampled socket displacement exceeds a threshold; this is a heuristic, not a measurement of the fastest frame or exact viewer blur. Surface-only/hidden cutouts are skipped. Attack expression swapping is opt-in clip metadata (`expression` with `part`, `texture`, `start`, `end`); no alternate expression art is inferred or supplied. These features reuse the current Nemsis rig, not a new hierarchical player.', '',
      '## Methodology', 'The companion `Scripts/Tools/analyze_reference_anims.py` enumerates every non-FX XML clip per folder, aggregates root-frame repeats and delays, nested Composite counts, changed image rectangles, blur tags and FX types. Its input path must be supplied; reference data is not vendored. `fx*.xml` files contain multiple top-level elements and are parsed inside a synthetic root. See the script for exact definitions.']
    args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text('\n'.join(rows)+'\n',encoding='utf-8')
    print(f'{len(folders)} folders, {sum(total.values())} animation XMLs, {len(errors)} errors -> {args.output}')
    if errors:
        for e in errors[:10]:print(e)
        raise SystemExit(1)
if __name__=='__main__':main()
