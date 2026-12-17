"""Regenera os dois gráficos da loja. Requer Pillow e a fonte Roboto do Flutter.
Uso: python scripts/gerar_material_loja.py CAMINHO_DO_FLUTTER
"""
from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "store" / "pt-BR"
TEAL, PAPER, INK, CORAL = "#186A60", "#F5F4ED", "#193734", "#E88957"
S = 4


def scaled(rect):
    return tuple(round(v * S) for v in rect)


def icon():
    # Reproduz o vetor Android mipmap-anydpi/ic_launcher.xml.
    im = Image.new("RGBA", (512 * S, 512 * S), TEAL)
    draw = ImageDraw.Draw(im)
    def coords(items):
        return tuple(round(v * 512 * S / 108) for v in items)
    draw.rounded_rectangle(coords((32, 28, 76, 80)),
                           radius=round(4 * 512 * S / 108), fill=PAPER)
    for line in [(43,39,65,44), (43,51,65,56), (43,63,56,68)]:
        draw.rectangle(coords(line), fill=INK)
    draw.polygon([coords(point) for point in
                  [(56,67),(61,62),(66,67),(77,56),(82,61),(66,77)]], fill=CORAL)
    im.resize((512,512), Image.Resampling.LANCZOS).save(OUT / "icon-512.png", optimize=True)


def feature(fonts):
    im = Image.new("RGB", (1024*S, 500*S), PAPER)
    d = ImageDraw.Draw(im)
    def box(rect, radius, fill):
        d.rounded_rectangle(scaled(rect), radius=radius*S, fill=fill)
    def text(x, y, value, size, weight, fill):
        font = ImageFont.truetype(str(fonts / f"Roboto-{weight}.ttf"), size*S)
        d.text((x*S,y*S), value, font=font, fill=fill, anchor="lt")
    # Simple illustration of organized work, not a screenshot or duplicate icon.
    d.ellipse(scaled((604,-98,1160,606)), fill="#D9EAE0")
    box((694, 88, 932, 396), 30, "#B4D5C6")
    box((650, 101, 888, 409), 30, TEAL)
    for y in [143, 211, 279]:
        box((678,y,859,y+52), 12, PAPER)
        box((690,y+12,719,y+41), 7, "#D9EAE0")
        d.line([scaled((697,y+26)),scaled((704,y+33)),scaled((714,y+20))],
               fill=TEAL, width=4*S, joint="curve")
        box((733,y+13,839,y+22), 4, INK)
        box((733,y+30,804,y+37), 3, "#A2BDB0")
    box((677, 355, 859, 373), 8, CORAL)
    text(72, 107, "Meu Ofício", 76, "Black", INK)
    text(76, 211, "Seu trabalho,", 42, "Bold", TEAL)
    text(76, 264, "organizado.", 42, "Bold", TEAL)
    box((77, 342, 129, 349), 3, CORAL)
    text(76, 380, "Clientes · Pedidos · Finanças", 28, "Medium", INK)
    im.resize((1024,500), Image.Resampling.LANCZOS).save(
        OUT / "feature-1024x500.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    icon()
    feature(Path(sys.argv[1]) / "bin/cache/artifacts/material_fonts")
