#!/usr/bin/env python3
"""Guard the user's approved motion/gameplay during the VFX-only polish pass."""
import subprocess
from pathlib import Path
import numpy as np
from PIL import Image

ROOT=Path(__file__).resolve().parents[2]
BASELINE='122ae24'


def main():
    preserved=[
        'Assets/Mutants/Cheester/Cheester_Motion.json',
        'Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json',
        'Assets/Mutants/Cheester/Cheester_Rig.json',
        'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json',
        'Scripts/Mutants/AttackDirector.gd','Scripts/Mutants/MoveChoreography.gd',
        'Scripts/Mutants/MutantRig.gd','Scripts/Mutants/MutantMoves.gd',
        'Scripts/Mutants/CheesterStudio.gd','CombatSpriteAnimator.gd',
        'CombatScene.gd','Scripts/Managers/CombatVisualController.gd',
        'TurnManager.gd','CharacterStats.gd','GameManager.gd',
        'Scripts/Managers/SaveManager.gd','Scripts/Mutants/RigDefeatDebris.gd',
        'Data/mutants.json','Data/game_data.json',
    ]
    for path in preserved:
        expected=subprocess.check_output(['git','show',f'{BASELINE}:{path}'],cwd=ROOT)
        assert (ROOT/path).read_bytes()==expected, f'Unapproved motion/rules change: {path}'
    print(f'PASS: {len(preserved)} approved animation/rig/delivery/contact/gameplay/UI/catalog/save files byte-identical to {BASELINE}')
    allowed={
        'Scripts/Mutants/AttackVFX.gd','Scripts/Mutants/AttackVFXComposer.gd',
        'Scripts/Mutants/AttackVFXComposer.gd.uid','Scripts/Mutants/AttackVFXLayer.gd',
        'Scripts/Mutants/AttackVFXLayer.gd.uid','Scripts/tests/test_attack_vfx.gd',
        'Scripts/tests/test_attack_vfx.gd.uid','Scripts/tools/build_attack_vfx_textures.py',
        'Scripts/tools/check_vfx_scope.py','docs/VFX_POLISH.md',
        'docs/ATTACK_CHOREOGRAPHY.md','HANDOFF.md',
    }
    changed=subprocess.check_output(['git','diff','--name-only',BASELINE],cwd=ROOT,text=True).splitlines()
    untracked=subprocess.check_output(['git','ls-files','--others','--exclude-standard'],cwd=ROOT,text=True).splitlines()
    for path in set(changed+untracked):
        assert path in allowed or path.startswith('Assets/VFX/Attacks/'), f'Outside VFX polish scope: {path}'
    print('PASS: patch limited to effect rendering, original effect textures, tests and documentation')
    total=0
    textures=sorted((ROOT/'Assets/VFX/Attacks').glob('*.png'))
    assert {p.stem for p in textures}=={'SoftGlow','SmokeWisp','Spark','StarFlare'}
    for path in textures:
        image=Image.open(path)
        assert image.mode=='RGBA' and image.size==(256,256),path
        alpha=np.asarray(image)[:,:,3]
        assert alpha.max()>180 and alpha[0,:].max()==alpha[-1,:].max()==alpha[:,0].max()==alpha[:,-1].max()==0,path
        assert Path(str(path)+'.import').exists()
        total+=path.stat().st_size
    assert total<40*1024,total
    print(f'PASS: four original transparent 256px texture assets, {total:,} PNG bytes total; no videos/sheets/large artifacts')
    composer=(ROOT/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
    for forbidden in ['randf(', 'randi(', 'RandomNumberGenerator.new(', 'create_timer(', 'create_tween(', '.seek_time(', '.advance(', 'Engine.time_scale', 'get_ticks_']:
        assert forbidden not in composer,forbidden
    print('PASS: effect composition has no RNG, wall clock, timers, tweens or fighter/global-clock writes')
    print('Offline scope/assets guard only. Run test_attack_vfx.gd and visually review the actual game.')


if __name__=='__main__':main()
