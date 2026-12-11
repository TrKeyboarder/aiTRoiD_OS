#!/usr/bin/env python3
"""Makes the text strips of the preparation screen (pc-prepare), drawn with Roboto at twice their
size on a 1080-line screen. pc-prepare has no font engine; it scales them to the screen.
The logo/art image is our own aiTRoiD logo (bootlog/prepare/art.png), checked into this tree;
this script never regenerates it. Run after changing a text: python3 make_assets.py (needs Pillow)."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
TOP = HERE.parents[4]
FONT = TOP / 'external/roboto-fonts/font/3.015/Roboto-Regular.ttf'

TITLE, NOTE, STAGE = (92, 500, (255, 255, 255)), (48, 400, (196, 188, 214)), (42, 400, (245, 178, 110))

# name -> (style, text by language). The stage names are pc_prepare.cpp's.
TEXTS = {
    'title': (TITLE, {'en': 'Preparing the system', 'pt': 'Preparando o sistema', 'es': 'Preparando el sistema'}),
    'note': (NOTE, {'en': 'The first start takes a few minutes.',
                    'pt': 'A primeira inicialização leva alguns minutos.',
                    'es': 'El primer inicio tarda unos minutos.'}),
    'starting': (STAGE, {'en': 'Starting', 'pt': 'Iniciando', 'es': 'Iniciando'}),
    'unpacking': (STAGE, {'en': 'Unpacking the system', 'pt': 'Descompactando o sistema',
                          'es': 'Descomprimiendo el sistema'}),
    'runtime': (STAGE, {'en': 'Preparing apps', 'pt': 'Preparando os aplicativos',
                        'es': 'Preparando las aplicaciones'}),
    'graphics': (STAGE, {'en': 'Starting the screen', 'pt': 'Iniciando a tela', 'es': 'Iniciando la pantalla'}),
}


def render(text, style):
    size, weight, rgb = style
    face = ImageFont.truetype(str(FONT), size)
    try:
        face.set_variation_by_axes([weight])
    except (OSError, AttributeError):
        pass
    left, _, right, _ = face.getbbox(text)
    ascent, descent = face.getmetrics()
    image = Image.new('RGBA', (right - left + 8, ascent + descent), rgb + (0,))
    ImageDraw.Draw(image).text((4 - left, 0), text, font=face, fill=rgb + (255,))
    return image


def main():
    for name, (style, texts) in TEXTS.items():
        for lang, text in texts.items():
            render(text, style).save(HERE / f'{name}-{lang}.png', optimize=True)


if __name__ == '__main__':
    main()
