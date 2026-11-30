"""Вшивает тайлы карты и спрайты декора в index.html как data:URI.

После запуска index.html не зависит от папки tiles/ и от oak_woods_v1.0/decorations/.
Запуск: python inline_assets.py
"""
import base64
import io
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))

TILES = ['ground_top', 'ground_body', 'plat_a', 'plat_b', 'plat_c', 'pillar']
DECOR = ['grass_1', 'grass_2', 'grass_3', 'rock_1', 'rock_2', 'rock_3',
         'sign', 'lamp', 'fence_1', 'fence_2', 'shop']


def data_uri(path):
    with open(path, 'rb') as f:
        return 'data:image/png;base64,' + base64.b64encode(f.read()).decode('ascii')


html_path = os.path.join(HERE, 'index.html')
src = io.open(html_path, encoding='utf-8').read()
if 'data:image/png;base64' in src:
    raise SystemExit('index.html уже содержит data:URI — нечего делать')

# ---- CSS: url(tiles/x.png) -> var(--t-x) -----------------------------------
for name in TILES:
    src = src.replace('url(tiles/%s.png)' % name, 'var(--t-%s)' % name)

vars_css = '\n'.join(
    '    --t-%s:url("%s");' % (name, data_uri(os.path.join(HERE, 'tiles', name + '.png')))
    for name in TILES)
src = src.replace(':root{\n', ':root{\n' + vars_css + '\n', 1)

# ---- JS: декор -> data:URI -------------------------------------------------
decor_map = {n: data_uri(os.path.join(ROOT, 'oak_woods_v1.0', 'decorations', n + '.png'))
             for n in DECOR}
js_map = ',\n    '.join("%s:'%s'" % (n, decor_map[n]) for n in DECOR)
src = src.replace(
    "  const D = '../../oak_woods_v1.0/decorations/';",
    '  const ASSET = {\n    ' + js_map + '\n  };\n  const D = (n) => ASSET[n];')
src = re.sub(r"D\+'([a-z0-9_]+)\.png'", r"D('\1')", src)

io.open(html_path, 'w', encoding='utf-8', newline='\n').write(src)
print('index.html: %.1f KB' % (os.path.getsize(html_path) / 1024))
