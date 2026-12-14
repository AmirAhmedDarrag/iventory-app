"""Makes the Google Play pictures: python3 store/google-play/graphics/build.py (needs Google Chrome).
The screens in src/ come from apps/representative/integration_test/store_shots_test.dart."""
import pathlib, subprocess
here = pathlib.Path(__file__).resolve().parent
root = here.parents[2]
fonts = root / 'packages/design_system/assets/fonts'
face = ''.join(f'@font-face{{font-family:P;font-weight:{w};src:url({(fonts / f"IBMPlexSansArabic-{n}.ttf").as_uri()})}}' for w, n in ((400, 'Regular'), (500, 'Medium'), (600, 'SemiBold')))

def render(html, out, w, h, clear=False):
    page = here / '.page.html'
    page.write_text(f'<!doctype html><meta charset=utf-8><style>{face}*{{box-sizing:border-box;margin:0}}body{{width:{w}px;height:{h}px;overflow:hidden;font-family:P;position:relative}}body *{{position:absolute}}</style>{html}')
    try:
        subprocess.run(['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '--headless', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', f'--window-size={w},{h}', f'--screenshot={out}', page.as_uri()], check=True, stderr=subprocess.DEVNULL)
    finally:
        page.unlink()

INK, TEAL, WASH, MANGO = '#0A2E38', '#0B6271', '#EAF1F2', '#FFB224'
# The status bar's empty strip at the top of each picture is cut short.
def phone(src, w, x, y, edge):
    cut = w * .062
    h = w * 2185 / 1005 - cut
    return f'<div style="left:{x}px;top:{y}px;width:{w + 22}px;height:{h + 22}px;border:11px solid {edge};border-radius:58px;overflow:hidden;background:#fff"><img src="src/{src}.png" style="left:0;top:{-cut}px;width:{w}px"></div>'

SHOTS = [
    ('today', INK, 'يومك كله أمامك', 'Your whole day, up front'),
    ('customers', WASH, 'عملاؤك بترتيب الزيارة', 'Customers in visiting order'),
    ('sale', TEAL, 'بِع حتى بدون إنترنت', 'Sell with no internet'),
    ('receipt', WASH, 'إيصال بلوجو شركتك', 'Receipts with your logo'),
    ('office-invoice', INK, 'سلّم فواتير المكتب الجاهزة', 'Deliver prepared invoices'),
    ('stock', WASH, 'اعرف ما في عهدتك', 'Know the stock you carry'),
    ('records', TEAL, 'كل عملية وحالتها', 'Every record and its status'),
]
for lang in ('ar', 'en'):
    for i, (name, bg, ar, en) in enumerate(SHOTS, 1):
        light = bg == WASH
        side = 'right' if lang == 'ar' else 'left'
        render(f'<body style="background:{bg}"><div style="{side}:90px;top:104px;width:38px;height:38px;background:{MANGO}"></div>'
               f'<div dir={"rtl" if lang == "ar" else "ltr"} style="{side}:90px;top:158px;width:900px;font-size:{76 if lang == "ar" else 68}px;line-height:1.35;font-weight:600;color:{INK if light else "#fff"}">{ar if lang == "ar" else en}</div>'
               + phone(f'{lang}-{name}', 730, 164, 330, INK if light else '#061E25') + '</body>',
               here / f'screenshots-{lang}/{i}-{name}.png', 1080, 1920)

# Google rounds the corners itself, so the square is full.
mark = (root / 'brand/mark-representative.svg').read_text().replace('rx="21"', 'rx="0"').replace('width="96" height="96" role', 'width="512" height="512" role')
render(mark, here / 'icon-512.png', 512, 512)
word = (root / 'brand/lockup-dark.svg').as_uri()
for lang, line in (('ar', 'البيع والتحصيل في الطريق،<br>حتى بدون إنترنت'), ('en', 'Field sales and collections,<br>even with no internet')):
    render(f'<body style="background:{INK}"><div style="left:-60px;top:0;width:470px;height:500px;background:{TEAL};border-bottom-right-radius:190px"></div>'
           + phone(f'{lang}-today', 250, 84, 64, '#061E25') +
           f'<img src="{word}" style="right:80px;top:118px;height:84px"><div dir={"rtl" if lang == "ar" else "ltr"} style="right:80px;top:252px;width:500px;font-size:{40 if lang == "ar" else 36}px;line-height:1.5;font-weight:500;color:#fff;text-align:right">{line}</div></body>',
           here / f'feature-graphic-{lang}.png', 1024, 500)
# The store takes 24-bit pictures without transparency.
for f in [*here.glob('screenshots-*/*.png'), *here.glob('feature-*.png')]:
    t = f.with_suffix('.tmp.png')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-pix_fmt', 'rgb24', t], check=True)
    t.replace(f)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', here / 'icon-512.png', '-pix_fmt', 'rgba', here / 'icon.tmp.png'], check=True)
(here / 'icon.tmp.png').replace(here / 'icon-512.png')
