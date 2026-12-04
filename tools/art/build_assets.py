"""Regenerate every procedural sprite used by AlienHellRift.

    python3 tools/art/build_assets.py            # run from the project root

Needs: Pillow + numpy.  Output goes straight into res://Assets/.
"""
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import heroes, enemies, gear, ui, props, menubg, dress

root = os.path.abspath(os.path.join(here, '..', '..', 'Assets'))
heroes.build(os.path.join(root, 'Heroes'))
enemies.build(os.path.join(root, 'Enemies'))
gear.build(root)
ui.build(root)
props.build(root)
menubg.build(root)
dress.build(root)
print('assets written to', root)
