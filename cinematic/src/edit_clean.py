"""v2 edit without any text (input for the AI repaint). Usage: python3 edit_clean.py OUT.mp4"""
import sys
sys.path.insert(0, '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/tools')
from PIL import Image
import edit as E
E.text_layer = lambda *a, **k: Image.new('RGBA', (E.W, E.H), (0, 0, 0, 0))
sys.argv = [sys.argv[0], sys.argv[1], '0', str(E.T_TITLE[0])]
E.main()
