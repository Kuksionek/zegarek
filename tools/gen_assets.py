# Generuje grafiki tarczy "Kurier" (480x480, Amazfit GTR 3 Pro) - wlasny styl, bez cudzych znakow.
import os, math, subprocess, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'gtr-3-pro')
os.makedirs(OUT, exist_ok=True)
FB = '/usr/share/fonts/opentype/inter/Inter-Bold.otf'
OR = (255, 138, 31); OR2 = (255, 190, 90); WH = (255, 238, 214); DIM = (70, 48, 22)
def save(im, n): im.save(os.path.join(OUT, n))

def glow_text(txt, size, w, h, col, glow=True, gscale=6):
    f = ImageFont.truetype(FB, size)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bb = d.textbbox((0, 0), txt, font=f)
    x = (w - (bb[2] - bb[0])) // 2 - bb[0]; y = (h - (bb[3] - bb[1])) // 2 - bb[1]
    if glow:
        g = Image.new('RGBA', (w, h), (0, 0, 0, 0)); gd = ImageDraw.Draw(g)
        gd.text((x, y), txt, font=f, fill=OR + (200,))
        g = g.filter(ImageFilter.GaussianBlur(gscale))
        im = Image.alpha_composite(im, g)
        d = ImageDraw.Draw(im)
    d.text((x, y), txt, font=f, fill=col + (255,))
    return im

# cyfry duze (godzina/minuta), male (sekundy), drobne (dane)
BW, BH = 66, 100
for i in range(10):
    save(glow_text(str(i), 104, BW, BH, OR2), f'big_{i}.png')
save(glow_text(':', 96, 22, BH, OR2), 'colon.png')
for i in range(10):
    save(glow_text(str(i), 40, 28, 44, OR, glow=False), f'sec_{i}.png')
for i in range(10):
    save(glow_text(str(i), 27, 20, 30, WH, glow=False), f'd_{i}.png')
for n, t, wd in [('minus', '-', 14), ('dot', '.', 8), ('pct', '%', 26), ('deg', '\u00b0', 14), ('km', 'km', 38)]:
    save(glow_text(t, 24 if n != 'km' else 20, wd, 30, OR2, glow=False), f'd_{n}.png')
for i, t in enumerate(['PN', 'WT', '\u015aR', 'CZ', 'PT', 'SO', 'ND']):
    save(glow_text(t, 24, 50, 30, OR, glow=False), f'week_{i}.png')

# tlo: pierscien, ikony, separatory, kropka daty
def svg_to_png(svg, out, w, h):
    p = out + '.svg'
    open(p, 'w').write(svg)
    subprocess.check_call(['rsvg-convert', '-w', str(w), '-h', str(h), '-o', out, p])
    os.remove(p)
def icon(kind, x, y, c='#FF8A1F'):
    if kind == 'heart':
        return f'<path transform="translate({x},{y})" d="M12 22 C2 14 0 9 0 6 C0 2 3 0 6 0 C9 0 11 2 12 4 C13 2 15 0 18 0 C21 0 24 2 24 6 C24 9 22 14 12 22Z" fill="#FF4D6A"/>'
    if kind == 'steps':
        return f'<g transform="translate({x},{y})" fill="{c}"><ellipse cx="6" cy="14" rx="5" ry="7"/><ellipse cx="17" cy="7" rx="5" ry="7"/></g>'
    if kind == 'flame':
        return f'<path transform="translate({x},{y})" d="M12 0 C14 6 22 9 22 17 C22 23 17 26 12 26 C7 26 2 23 2 17 C2 13 5 11 6 8 C8 10 9 11 10 11 C10 7 11 4 12 0Z" fill="#FF6A2B"/><path transform="translate({x},{y})" d="M12 14 C13 17 17 18 17 21 C17 23 15 24 12 24 C9 24 7 23 7 21 C7 18 11 17 12 14Z" fill="#FFD34D"/>'
    if kind == 'drop':
        return f'<path transform="translate({x},{y})" d="M8 0 C12 7 16 11 16 16 C16 21 12 24 8 24 C4 24 0 21 0 16 C0 11 4 7 8 0Z" fill="#4DC3FF"/>'
    if kind == 'temp':
        return f'<g transform="translate({x},{y})"><rect x="6" y="0" width="8" height="18" rx="4" fill="{c}"/><circle cx="10" cy="21" r="7" fill="{c}"/></g>'
    if kind == 'stress':
        return f'<path transform="translate({x},{y})" d="M0 14 L5 14 L8 4 L13 24 L17 8 L20 14 L26 14" fill="none" stroke="#B58CFF" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>'
    if kind == 'bolt':
        return f'<path transform="translate({x},{y})" d="M10 0 L0 15 L8 15 L5 26 L18 9 L10 9Z" fill="#7CFF6B"/>'
    if kind == 'pin':
        return f'<path transform="translate({x},{y})" d="M10 0 C16 0 20 4 20 10 C20 17 10 26 10 26 C10 26 0 17 0 10 C0 4 4 0 10 0Z" fill="{c}"/><circle cx="{x+10}" cy="{y+10}" r="4" fill="#000"/>'
bg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="480" height="480" viewBox="0 0 480 480">
<defs><radialGradient id="g" cx="50%" cy="48%" r="60%"><stop offset="0" stop-color="#1b1208"/><stop offset="1" stop-color="#000"/></radialGradient></defs>
<rect width="480" height="480" fill="url(#g)"/>
<circle cx="240" cy="240" r="228" fill="none" stroke="#2a1c0c" stroke-width="10"/>
<g stroke="#3b2a14" stroke-width="2"><line x1="190" y1="62" x2="190" y2="92"/><line x1="290" y1="62" x2="290" y2="92"/></g>
{icon('flame', 88, 62)}{icon('temp', 196, 60, '#FF8A1F')}{icon('stress', 296, 62)}{icon('drop', 196, 96)}
<rect x="145" y="262" width="190" height="2" fill="none"/>
{icon('steps', 98, 346)}{icon('heart', 262, 348)}{icon('pin', 120, 384)}{icon('bolt', 190, 416)}
<rect x="265" y="130" width="8" height="8" rx="2" fill="#FF8A1F"/>
</svg>'''
svg_to_png(bg, os.path.join(OUT, 'bg.png'), 480, 480)

# pierscien baterii: 20 poziomow (przezroczyste PNG)
N = 20; S = 4
for k in range(N):
    im = Image.new('RGBA', (480 * S, 480 * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    frac = (k + 1) / N
    bbox = [12 * S, 12 * S, 468 * S, 468 * S]
    d.arc(bbox, -90, -90 + 360 * frac, fill=OR + (255,), width=10 * S)
    im = im.resize((480, 480), Image.LANCZOS)
    glow = im.filter(ImageFilter.GaussianBlur(5))
    im = Image.alpha_composite(glow, im)
    save(im, f'ring_{k}.png')

# klatki kuriera (scooter + torba), 190x73, 4 klatki petla
def courier(fr):
    rot = fr * 30; dash = -6 * fr; bounce = -2 if fr % 2 else 0
    def wheel(cx, cy):
        sp = ''.join(f'<line x1="{cx}" y1="{cy}" x2="{cx + 18 * math.cos(math.radians(rot + a)):.1f}" y2="{cy + 18 * math.sin(math.radians(rot + a)):.1f}" stroke="#bbb" stroke-width="3" stroke-linecap="round"/>' for a in (0, 120, 240))
        return f'<circle cx="{cx}" cy="{cy}" r="23" fill="#151515" stroke="#0b0b0b" stroke-width="3"/><circle cx="{cx}" cy="{cy}" r="19" fill="#2c2c2c"/>{sp}<circle cx="{cx}" cy="{cy}" r="5" fill="#FF8A1F"/>'
    sl = ''.join(f'<line x1="{x + fr * 4}" y1="{y}" x2="{x + fr * 4 + 34}" y2="{y}" stroke="#FFB96B" stroke-width="3" stroke-linecap="round" opacity="{o}"/>' for x, y, o in [(4, 40, .8), (0, 62, .6), (10, 84, .7)])
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="380" height="146" viewBox="0 0 380 146">
<line x1="0" y1="134" x2="380" y2="134" stroke="#FF8A1F" stroke-width="4" stroke-dasharray="12 12" stroke-dashoffset="{dash}" opacity=".55"/>
{sl}
{wheel(110, 108)}{wheel(290, 108)}
<g transform="translate(0,{bounce})" stroke="#0b0b0b" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">
 <path d="M96 90 C98 72 126 66 150 70 L214 74 C246 76 262 86 270 98 L268 104 L120 104 C104 104 94 100 96 90Z" fill="#FF8A1F"/>
 <path d="M262 98 L252 52 L268 48" fill="none" stroke-width="8" stroke="#0b0b0b"/>
 <path d="M262 98 L252 52 L268 48" fill="none" stroke-width="4" stroke="#CFCFCF"/>
 <rect x="246" y="38" width="36" height="9" rx="4" fill="#222"/>
 <rect x="52" y="30" width="84" height="64" rx="8" fill="#FF8A1F"/>
 <rect x="52" y="30" width="84" height="16" rx="8" fill="#FFB347"/>
 <rect x="62" y="56" width="64" height="8" rx="4" fill="#FFF3DF" stroke="none"/>
 <path d="M86 70 L96 70 L90 86 L104 66 L94 66 L98 52" fill="none" stroke="#FFD34D" stroke-width="3.5" transform="translate(-4,6)"/>
 <path d="M146 76 L196 66 L214 40 L226 44 L214 74 L170 90Z" fill="#2E7DFF"/>
 <path d="M214 40 L246 44 L256 52" fill="none" stroke="#2E7DFF" stroke-width="9"/>
 <circle cx="258" cy="50" r="6" fill="#F2B98C"/>
 <path d="M170 90 L190 100 L186 112 L226 108" fill="none" stroke="#2A2F4F" stroke-width="10"/>
 <circle cx="212" cy="26" r="15" fill="#F2B98C"/>
 <path d="M196 26 C196 10 226 8 228 26 L214 26 Z" fill="#FF8A1F"/>
 <rect x="194" y="24" width="38" height="6" rx="3" fill="#FFF3DF" stroke="none"/>
</g></svg>'''
for fr in range(4):
    svg_to_png(courier(fr), os.path.join(OUT, f'cour_{fr}.png'), 190, 73)

# ikona aplikacji i podglad (324x324)
ic = Image.new('RGBA', (120, 120), (0, 0, 0, 255)); di = ImageDraw.Draw(ic)
di.ellipse([8, 8, 112, 112], outline=OR + (255,), width=6)
cf = Image.open(os.path.join(OUT, 'cour_0.png')).convert('RGBA').resize((92, 36))
ic.alpha_composite(cf, (14, 42)); save(ic.convert('RGB'), 'icon.png')
pv = Image.open(os.path.join(OUT, 'bg.png')).convert('RGBA')
pv.alpha_composite(Image.open(os.path.join(OUT, 'ring_18.png')))
x0 = 67
for i, ch in enumerate('1109'):
    xx = x0 + (i * BW if i < 2 else i * BW + 22)
    pv.alpha_composite(Image.open(os.path.join(OUT, f'big_{ch}.png')), (xx, 156))
pv.alpha_composite(Image.open(os.path.join(OUT, 'colon.png')), (x0 + 2 * BW, 156))
for i, ch in enumerate('42'): pv.alpha_composite(Image.open(os.path.join(OUT, f'sec_{ch}.png')), (x0 + 286 + 6 + i * 28, 212))
pv.alpha_composite(Image.open(os.path.join(OUT, 'cour_0.png')), (145, 262))
def dig(s, x, y):
    for ch in s:
        n = {'-': 'd_minus', '.': 'd_dot', '%': 'd_pct', '\u00b0': 'd_deg'}.get(ch, f'd_{ch}')
        im = Image.open(os.path.join(OUT, n + '.png')); pv.alpha_composite(im, (x, y)); x += im.width
dig('412', 120, 62); dig('22\u00b0', 222, 62); dig('65', 326, 62); dig('89%', 222, 96)
dig('3955', 124, 346); dig('80', 288, 348); dig('3.20', 146, 384); dig('99%', 214, 416)
pv.alpha_composite(Image.open(os.path.join(OUT, 'week_4.png')), (155, 122)); dig('18', 219, 122); dig('12', 277, 122)
pv.convert('RGB').resize((324, 324), Image.LANCZOS).save(os.path.join(OUT, 'preview.png'))
print('ok', len(os.listdir(OUT)))
