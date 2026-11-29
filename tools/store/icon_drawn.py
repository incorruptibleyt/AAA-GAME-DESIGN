"""icon_drawn.py out.svg [eyes=cyan mheat=0.55 mang=-16 bg=purple]: code-drawn vector Bone King icon. Render: node tools/store/svg_render.js out.svg out.png 1024"""
import math, sys

opt = dict(a.split("=", 1) for a in sys.argv[2:])
BG = opt.get("bg", "purple")
NOBG = "nobg" in opt
OUT = "#1a0b16"
W = 12  # inner line weight

BGS = {
    "purple": ("#e2b0ff", "#8a3ee0", "#3a0f78", "#12042a"),
    "teal": ("#8ff8e8", "#18a0a4", "#07404d", "#021a22"),
    "crimson": ("#ffb09a", "#c8283f", "#520a1c", "#1c0208"),
}


def link_cols(h):
    # one material: steel that runs hot near the mouth
    if h > 0.75:
        return "#ff7424", "#fff2a8"
    return "#5a5668", "#dfe6f2"


def ring(cx, cy, rx, ry, ang, heat):
    body, hi = link_cols(heat)
    t = f'transform="rotate({ang:.1f} {cx:.1f} {cy:.1f})"'
    s = ""
    if heat > 0.3:
        s += f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx}" ry="{ry}" fill="none" stroke="#ff6a1a" stroke-width="100" opacity="{0.4*heat:.2f}" filter="url(#b18)" {t}/>'
    s += f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx}" ry="{ry}" fill="none" stroke="{OUT}" stroke-width="70" {t}/>'
    s += f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx}" ry="{ry}" fill="none" stroke="{body}" stroke-width="44" {t}/>'
    # lower half in shadow (cel)
    s += f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx}" ry="{ry}" fill="none" stroke="#000" stroke-opacity="0.28" stroke-width="44" stroke-dasharray="{math.pi*(rx+ry)/2:.0f} {math.pi*(rx+ry)/2:.0f}" {t}/>'
    s += f'<ellipse cx="{cx:.1f}" cy="{cy-10:.1f}" rx="{rx}" ry="{ry}" fill="none" stroke="{hi}" stroke-width="10" stroke-dasharray="{rx*1.2:.0f} {rx*6:.0f}" stroke-dashoffset="{rx*2.5:.0f}" stroke-linecap="round" {t}/>'
    return s


def bar(cx, cy, length, ang, heat, w=50):
    body, hi = link_cols(heat)
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    dx, dy = ca * length / 2, sa * length / 2
    x1, y1, x2, y2 = cx - dx, cy - dy, cx + dx, cy + dy
    s = ""
    if heat > 0.3:
        s += f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="#ff6a1a" stroke-width="110" stroke-linecap="round" opacity="{0.4*heat:.2f}" filter="url(#b18)"/>'
    s += f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{OUT}" stroke-width="{w+24}" stroke-linecap="round"/>'
    s += f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{body}" stroke-width="{w}" stroke-linecap="round"/>'
    nx, ny = -sa, ca
    # cel shadow on the lower side, groove, highlight on top
    s += f'<line x1="{x1+nx*12:.1f}" y1="{y1+ny*12:.1f}" x2="{x2+nx*12:.1f}" y2="{y2+ny*12:.1f}" stroke="#000" stroke-opacity="0.28" stroke-width="22" stroke-linecap="round"/>'
    s += f'<line x1="{x1+dx*0.2:.1f}" y1="{y1+dy*0.2:.1f}" x2="{x2-dx*0.2:.1f}" y2="{y2-dy*0.2:.1f}" stroke="{OUT}" stroke-width="10" stroke-linecap="round" opacity="0.8"/>'
    s += f'<line x1="{x1-nx*14+dx*0.15:.1f}" y1="{y1-ny*14+dy*0.15:.1f}" x2="{x2-nx*14-dx*0.4:.1f}" y2="{y2-ny*14-dy*0.4:.1f}" stroke="{hi}" stroke-width="9" stroke-linecap="round"/>'
    return s


def chain(my, mrx):
    step = float(opt.get("cstep", 176))
    back, front = "", ""
    for side, ang in ((-1, float(opt.get("lang", 30))), (1, float(opt.get("rang", 38)))):
        ex = 512 + side * (mrx - 34)
        ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        for k in range(1, int(opt.get("nlinks", 4))):
            d = float(opt.get("d0", 120)) + step * (k - 1)
            cx, cy = ex + side * ca * d, my + side * sa * d
            heat = 0.55 if k == 1 else 0.0
            piece = bar(cx, cy, 200, ang, heat, 58) if k % 2 else ring(cx, cy, 124, 70, ang, heat)
            if side < 0:
                back = piece + back
            else:
                front = piece + front
    return back, front


UP = ("M 512 168 C 680 168 812 260 822 410 C 826 462 808 492 798 512 C 822 542 842 582 830 622 "
      "C 818 664 772 694 726 704 L 704 726 L 320 726 L 298 704 C 252 694 206 664 194 622 "
      "C 182 582 202 542 226 512 C 216 492 198 462 202 410 C 212 260 344 168 512 168 Z")
JAW = ("M 296 680 L 346 680 L 356 812 L 668 812 L 678 680 L 728 680 C 748 780 742 866 714 910 "
       "C 680 958 600 984 512 984 C 424 984 344 958 310 910 C 282 866 276 780 296 680 Z")
EYE_L = "M 266 448 C 320 414 428 446 492 508 C 500 568 474 626 410 634 C 338 642 278 610 268 548 C 262 508 258 470 266 448 Z"
EYE_R = "M 764 404 C 714 378 604 414 536 486 C 524 556 548 634 618 642 C 698 650 756 612 764 540 C 770 490 772 438 764 404 Z"


def build():
    c0, c1, c2, c3 = BGS[BG]
    E1, E2, E3 = ("#d8fff4", "#40ffd0", "#00a0c0") if opt.get("eyes") == "cyan" else ("#fff6b0", "#ffb42a", "#ff5a12")
    my = float(opt.get("mouthy", 792))
    mrx = float(opt.get("mrx", 150)) + 40
    back, front = chain(my, mrx)
    s = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">', "<defs>"]
    s.append(f'''
<radialGradient id="bg" cx="512" cy="400" r="760" gradientUnits="userSpaceOnUse">
 <stop offset="0" stop-color="{c0}"/><stop offset="0.3" stop-color="{c1}"/><stop offset="0.72" stop-color="{c2}"/><stop offset="1" stop-color="{c3}"/></radialGradient>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
 <stop offset="0" stop-color="#fff0a0"/><stop offset="0.3" stop-color="#ffc22a"/><stop offset="0.7" stop-color="#e57a0c"/><stop offset="1" stop-color="#9a3c06"/></linearGradient>
<radialGradient id="gem" cx="0.38" cy="0.32" r="0.7">
 <stop offset="0" stop-color="#ffd8e0"/><stop offset="0.25" stop-color="#ff3a52"/><stop offset="0.7" stop-color="#b0001e"/><stop offset="1" stop-color="#560010"/></radialGradient>
<radialGradient id="gem2" cx="0.38" cy="0.32" r="0.7">
 <stop offset="0" stop-color="#e0fff0"/><stop offset="0.3" stop-color="#3affa8"/><stop offset="0.75" stop-color="#00905a"/><stop offset="1" stop-color="#00402a"/></radialGradient>
<radialGradient id="eyeg" cx="0.5" cy="0.5" r="0.5">
 <stop offset="0" stop-color="#ffffff"/><stop offset="0.32" stop-color="{E1}"/><stop offset="0.58" stop-color="{E2}"/><stop offset="0.82" stop-color="{E3}" stop-opacity="0.75"/><stop offset="1" stop-color="{E3}" stop-opacity="0"/></radialGradient>
<radialGradient id="socket" cx="0.5" cy="0.62" r="0.62">
 <stop offset="0" stop-color="#6a1e10"/><stop offset="0.55" stop-color="#2c0a12"/><stop offset="1" stop-color="#12040a"/></radialGradient>
<radialGradient id="vig" cx="512" cy="460" r="740" gradientUnits="userSpaceOnUse">
 <stop offset="0.5" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.6"/></radialGradient>
<filter id="b8" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="8"/></filter>
<filter id="b18" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="18"/></filter>
<filter id="b34" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="34"/></filter>
<filter id="sil" x="-10%" y="-10%" width="120%" height="120%">
 <feMorphology in="SourceAlpha" operator="dilate" radius="{opt.get('sil', 15)}" result="d"/>
 <feFlood flood-color="{OUT}"/><feComposite in2="d" operator="in" result="o"/>
 <feGaussianBlur in="d" stdDeviation="18" result="sb"/><feOffset in="sb" dy="16" result="so"/>
 <feFlood flood-color="#000" flood-opacity="0.5"/><feComposite in2="so" operator="in" result="sh"/>
 <feMerge><feMergeNode in="sh"/><feMergeNode in="o"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<clipPath id="upc"><path d="{UP}"/></clipPath>
<clipPath id="jawc"><path d="{JAW}"/></clipPath>
</defs>''')
    if not NOBG:
        s.append('<rect width="1024" height="1024" fill="url(#bg)"/>')
        s.append('<rect width="1024" height="1024" fill="url(#vig)"/>')
        s.append(f'<ellipse cx="512" cy="{my}" rx="330" ry="170" fill="#ff6a1a" opacity="0.32" filter="url(#b34)"/>')

    if "onlybg" in opt:
        s.append("</svg>")
        return "\n".join(s)
    sc = float(opt.get("scale", 0.9))
    s.append(f'<g filter="url(#sil)"><g transform="translate(512 560) scale({sc}) translate(-512 -560)">')
    s.append(back)

    # mouth interior
    s.append(f'<rect x="318" y="{my-62}" width="388" height="124" rx="40" fill="#22060a"/>')
    s.append(f'<ellipse cx="512" cy="{my}" rx="190" ry="50" fill="#ff5a14" opacity="0.7" filter="url(#b18)"/>')

    # ---------- lower jaw ----------
    s.append(f'<path d="{JAW}" fill="#efdcb6"/>')
    s.append('<g clip-path="url(#jawc)">')
    s.append('<path d="M 600 812 L 740 700 L 760 1000 L 560 1000 Z" fill="#c99a68"/>')  # cel shadow right side
    s.append('<path d="M 400 930 C 470 960 560 962 640 930 L 660 1000 L 380 1000 Z" fill="#b8865a"/>')  # under-chin
    s.append(f'<ellipse cx="512" cy="820" rx="230" ry="60" fill="#ff7a20" opacity="0.55" filter="url(#b18)"/>')
    s.append('<path d="M 318 700 C 312 780 318 860 340 900" fill="none" stroke="#fff8ea" stroke-width="12" stroke-linecap="round" opacity="0.8"/>')
    s.append('</g>')
    s.append(f'<path d="{JAW}" fill="none" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    # chin cleft line

    # the bitten link: hot, clamped
    # lower teeth (in front of the bar)
    # the bitten link
    s.append(f'<ellipse cx="512" cy="{my}" rx="150" ry="74" fill="none" stroke="#ff6a1a" stroke-width="110" opacity="0.45" filter="url(#b18)"/>')
    lt = int(my + 52)
    for i, x in enumerate((408, 474, 540)):
        h = 42 if i == 1 else 38
        s.append(f'<path d="M {x} {lt} L {x+2} {lt-h+12} Q {x+38} {lt-h-8} {x+74} {lt-h+12} L {x+76} {lt} Z" fill="#fbf0d4" stroke="{OUT}" stroke-width="9" stroke-linejoin="round"/>')
        s.append(f'<path d="M {x+50} {lt-h+14} L {x+60} {lt-10}" stroke="#c9a070" stroke-width="10" stroke-linecap="round"/>')


    s.append(ring(512, my, float(opt.get("mrx", 150)), float(opt.get("mry", 72)), float(opt.get("mang", -8)), float(opt.get("mheat", 1.0))))
    # ---------- upper skull ----------
    s.append(f'<path d="{UP}" fill="#f1e0bc"/>')
    s.append('<g clip-path="url(#upc)">')
    # low-poly facets on the cranium (lighter planes)
    s.append('<path d="M 512 168 L 660 196 L 612 330 L 462 300 Z" fill="#fff6e2"/>')
    s.append('<path d="M 462 300 L 612 330 L 580 420 L 430 400 Z" fill="#f8ead0"/>')
    s.append('<path d="M 512 168 L 360 196 L 300 300 L 462 300 Z" fill="#fbf0da"/>')
    # cel shadow: right side of the head, hard edge
    s.append('<path d="M 690 190 C 780 250 840 360 834 470 C 830 560 860 640 780 700 L 900 760 L 900 150 Z" fill="#c9996a"/>')
    s.append('<path d="M 760 280 C 820 360 830 430 812 500 L 900 520 L 900 260 Z" fill="#a8774c"/>')
    # temple pinch shadows
    s.append('<path d="M 196 470 C 230 490 240 520 226 548 L 180 540 Z" fill="#c9996a"/>')
    s.append('<path d="M 830 470 C 796 490 786 520 800 548 L 850 540 Z" fill="#a8774c"/>')
    # under-cheekbone shadows
    s.append('<path d="M 210 640 C 260 650 300 670 320 726 L 200 726 Z" fill="#b8865a"/>')
    s.append('<path d="M 814 640 C 764 650 724 670 704 726 L 830 726 Z" fill="#9a6a44"/>')
    # under the nose / upper lip plane
    s.append('<path d="M 330 690 C 420 670 604 670 694 690 L 704 730 L 320 730 Z" fill="#c99a68"/>')
    # rim light (cool, left edge) and warm glow from the chain + eyes
    rim = opt.get("rim", "#9ff6ff")
    s.append(f'<path d="{UP}" fill="none" stroke="{rim}" stroke-width="26" transform="translate(-16 4)" opacity="0.8"/>')
    s.append(f'<ellipse cx="512" cy="740" rx="300" ry="90" fill="#ff7a20" opacity="0.5" filter="url(#b18)"/>')
    s.append('<ellipse cx="390" cy="640" rx="110" ry="40" fill="#ff8a30" opacity="0.45" filter="url(#b18)"/>')
    s.append('<ellipse cx="642" cy="652" rx="120" ry="44" fill="#ff8a30" opacity="0.45" filter="url(#b18)"/>')
    # crack from the crown into the brow, glowing inside
    crack = "M 618 196 L 590 262 L 628 300 L 596 372 L 612 410"
    s.append(f'<path d="{crack}" fill="none" stroke="{OUT}" stroke-width="15" stroke-linejoin="round" stroke-linecap="round"/>')
    s.append(f'<path d="{crack}" fill="none" stroke="#ffae40" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>')
    s.append('</g>')

    # brow ridges: left low and angry, right raised (sneer)
    s.append(f'<path d="M 236 404 C 320 372 440 404 512 476 L 496 512 C 430 454 340 432 262 452 Z" fill="#d6ad78" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    s.append(f'<path d="M 792 352 C 714 334 596 378 520 460 L 540 490 C 610 420 704 392 774 404 Z" fill="#b98a58" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    # sockets
    s.append(f'<path d="{EYE_L}" fill="url(#socket)" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    s.append(f'<path d="{EYE_R}" fill="url(#socket)" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    # eyes: right one bigger and hotter
    for cx, cy, r, core in ((388, 548, 66, 24), (646, 540, 82, 31)):
        s.append(f'<circle cx="{cx}" cy="{cy}" r="{r*2}" fill="{E3}" opacity="0.5" filter="url(#b34)"/>')
        s.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#eyeg)"/>')
        s.append(f'<circle cx="{cx}" cy="{cy}" r="{core}" fill="#ffffff"/>')
    # nose
    s.append(f'<path d="M 512 590 C 534 606 556 640 546 662 C 532 664 522 654 512 646 C 502 654 492 664 478 662 C 468 640 490 606 512 590 Z" fill="#22060a" stroke="{OUT}" stroke-width="9" stroke-linejoin="round"/>')
    s.append(f'<path d="{UP}" fill="none" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')

    # upper teeth: 4 big teeth clamped over the top of the link, one chipped
    for i, x in enumerate((336, 424, 512, 600)):
        h = 68 if i in (1, 2) else 62
        chip = i == 2
        if chip:
            d = f"M {x+2} 718 L {x+4} {718+h-16} Q {x+30} {718+h} {x+50} {718+h-30} L {x+70} {718+h-44} L {x+84} {718+h-20} L {x+86} 718 Z"
        else:
            d = f"M {x+2} 718 L {x+4} {718+h-16} Q {x+44} {718+h+8} {x+84} {718+h-16} L {x+86} 718 Z"
        s.append(f'<path d="{d}" fill="#fbf0d4" stroke="{OUT}" stroke-width="10" stroke-linejoin="round"/>')
        s.append(f'<path d="M {x+60} 728 L {x+64} {718+h-20}" stroke="#c9a070" stroke-width="12" stroke-linecap="round"/>')
        s.append(f'<path d="M {x+18} 730 L {x+18} {718+h-28}" stroke="#ffffff" stroke-width="7" stroke-linecap="round"/>')

    # ---------- crown: tilted, thick, one broken spike, dented ----------
    s.append(f'<g transform="rotate({opt.get("crot", -10)} 512 220)">')
    spikes = [
        ("M 268 214 L 252 118 L 286 132 L 300 96 L 372 196 Z", None),         # broken left spike
        ("M 404 196 L 512 6 L 620 196 Z", (512, 6)),
        ("M 652 196 L 800 54 L 770 218 Z", (800, 54)),
    ]
    for d, tip in spikes:
        s.append(f'<path d="{d}" fill="url(#gold)" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
        if tip:
            s.append(f'<circle cx="{tip[0]}" cy="{tip[1]}" r="28" fill="url(#gold)" stroke="{OUT}" stroke-width="{W}"/>')
            s.append(f'<circle cx="{tip[0]-8}" cy="{tip[1]-9}" r="8" fill="#fffbe0"/>')
    # spike shading (right halves darker)
    s.append('<path d="M 512 40 L 600 190 L 520 190 Z" fill="#8a3a06" opacity="0.35"/>')
    s.append('<path d="M 796 90 L 774 210 L 700 196 Z" fill="#8a3a06" opacity="0.35"/>')
    # band with thickness (underside lip)
    s.append(f'<path d="M 262 280 C 400 250 624 250 762 280 L 770 306 C 624 278 400 278 254 306 Z" fill="#8a3a06" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    s.append(f'<path d="M 262 282 C 400 252 624 252 762 282 L 776 200 C 630 176 394 176 248 200 Z" fill="url(#gold)" stroke="{OUT}" stroke-width="{W}" stroke-linejoin="round"/>')
    s.append('<path d="M 268 212 C 400 190 624 190 756 212" fill="none" stroke="#fff6c0" stroke-width="9" stroke-linecap="round"/>')
    # dent
    s.append(f'<path d="M 690 210 L 712 236 L 700 262" fill="none" stroke="{OUT}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>')
    # gems
    s.append(f'<ellipse cx="512" cy="234" rx="50" ry="42" fill="url(#gem)" stroke="{OUT}" stroke-width="{W}"/>')
    s.append('<ellipse cx="496" cy="220" rx="14" ry="9" fill="#ffffff" opacity="0.9"/>')
    s.append(f'<path d="M 530 204 L 520 236 L 538 258" fill="none" stroke="#5a0010" stroke-width="5" stroke-linecap="round"/>')
    s.append(f'<ellipse cx="366" cy="240" rx="24" ry="22" fill="url(#gem2)" stroke="{OUT}" stroke-width="9"/>')
    s.append(f'<ellipse cx="658" cy="240" rx="24" ry="22" fill="url(#gem2)" stroke="{OUT}" stroke-width="9"/>')
    s.append('</g>')

    s.append(front)
    s.append('</g></g>')
    s.append("</svg>")
    return "\n".join(s)


open(sys.argv[1], "w").write(build())
