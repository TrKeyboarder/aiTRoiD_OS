"""The installed GRUB's menu theme: the project's capybara (bootlog/logo.png), an icon for each kind of entry and one
theme.txt per text size, all of it for the memdisk built into the signed GRUB (build_iso.py), because Secure Boot
refuses fonts and pictures read from the disk (#203).

Stock GRUB's gfxmenu boot_menu draws its entries in one column (it has no layout property and no columns), so the
menu here is a vertical list with an icon per entry (the class pc-installd writes on each menuentry: aitroid, os,
windows, settings) and our aiTRoiD logo beside it. A horizontal menu would need a patch to gfxmenu's list component,
built into our own GRUB.

Every size of text gets its own theme-<px>.txt: item height and icons grow with the font (gfxmenu only takes
pixels for those), and the pictures are shared. The font name is the one grub2-mkfont gives (FONT_NAME).
"""
from pathlib import Path

from PIL import Image, ImageDraw

THEME_DIR = 'theme'
FONT_FAMILY = 'PC Mono'
BACKGROUND = '#1b1033'
TEXT = '#d9ccf5'
SELECTED = '#ffffff'
HINT = '#b8a6e8'
HIGHLIGHT = (255, 160, 50, 70)
SLICES = ('nw', 'n', 'ne', 'w', 'c', 'e', 'sw', 's', 'se')
ICON_PX = 128
TILE_PX = 1
# The capybara is drawn into a wide (12:5) background that GRUB scales to the screen's height (an image component is
# never scaled, so a picture sized for the panel covered the menu when the firmware fell back to 800x600). It
# sits in the left 0.48 of its height, which stays left of the menu (40%) from 4:3 to 21:9; the rest is background.
CANVAS = (2400, 1000)
MASCOT_BOX = (48, 200, 480, 800)


def font_name(px):
    """The name grub2-mkfont writes into the pf2 for -n FONT_FAMILY: family, style and size."""
    return f'{FONT_FAMILY} Regular {px}'


def theme_path(px):
    return f'{THEME_DIR}/pc-{px}.txt'


def theme_text(px):
    """theme-<px>.txt: the boot menu on the right, our aiTRoiD logo on the left, the countdown below."""
    font = font_name(px)
    height = px * 2
    icon = px * 3 // 2
    return f'''# Written by device/pc/pc_x86_64/iso/grub_theme.py
desktop-color: "{BACKGROUND}"
desktop-image: "background.png"
desktop-image-scale-method: "fitheight"
desktop-image-h-align: "left"
desktop-image-v-align: "center"
title-text: ""
terminal-font: "{font}"

+ boot_menu {{
    left = 40%
    top = 18%
    width = 54%
    height = 64%
    item_font = "{font}"
    selected_item_font = "{font}"
    item_color = "{TEXT}"
    selected_item_color = "{SELECTED}"
    item_height = {height}
    item_padding = {px // 2}
    item_icon_space = {px // 2}
    icon_width = {icon}
    icon_height = {icon}
    item_spacing = {px // 2}
    selected_item_pixmap_style = "select_*.png"
}}

+ label {{
    id = "__timeout__"
    left = 40%
    top = 86%
    width = 54%
    height = {height}
    font = "{font}"
    color = "{HINT}"
    align = "left"
    text = "Starting in %d s"
}}
'''


def draw_gear(size):
    """A plain gear for the firmware settings entry."""
    from math import cos, pi, sin
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    c, teeth = size / 2, 8
    points = []
    for i in range(teeth * 2):
        radius = size * (0.46 if i % 2 == 0 else 0.34)
        for step in (0, 0.5):
            angle = (i + step) * pi / teeth
            points.append((c + radius * cos(angle), c + radius * sin(angle)))
    draw.polygon(points, fill='#d9ccf5')
    draw.ellipse([c - size * 0.15, c - size * 0.15, c + size * 0.15, c + size * 0.15], fill=(0, 0, 0, 0))
    return img


def draw_computer(size):
    """A plain screen on a stand for another operating system."""
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle([size * 0.1, size * 0.15, size * 0.9, size * 0.65], radius=size * 0.06, outline='#d9ccf5',
                           width=max(2, size // 16))
    draw.rectangle([size * 0.45, size * 0.65, size * 0.55, size * 0.8], fill='#d9ccf5')
    draw.rounded_rectangle([size * 0.3, size * 0.8, size * 0.7, size * 0.88], radius=size * 0.03, fill='#d9ccf5')
    return img


def write_pictures(out, logo):
    """background.png (our aiTRoiD logo), the entry icons and the highlight slices under out (a theme/ folder)."""
    (out / 'icons').mkdir(parents=True, exist_ok=True)
    mascot = Image.open(logo).convert('RGBA')
    left, top, right, bottom = MASCOT_BOX
    mascot.thumbnail((right - left, bottom - top), Image.LANCZOS)
    canvas = Image.new('RGB', CANVAS, BACKGROUND)
    x = left + (right - left - mascot.width) // 2
    y = top + (bottom - top - mascot.height) // 2
    canvas.paste(mascot, (x, y), mascot)
    canvas.save(out / 'background.png', optimize=True)
    small = Image.open(logo).convert('RGBA')
    small.thumbnail((ICON_PX, ICON_PX), Image.LANCZOS)
    small.save(out / 'icons/aitroid.png', optimize=True)
    computer = draw_computer(ICON_PX)
    for name in ('os', 'windows'):
        computer.save(out / f'icons/{name}.png')
    draw_gear(ICON_PX).save(out / 'icons/settings.png')
    tile = Image.new('RGBA', (TILE_PX, TILE_PX), HIGHLIGHT)
    for part in SLICES:
        tile.save(out / f'select_{part}.png')


def write_theme(out, logo, sizes):
    """out/pc-<px>.txt for each size and the pictures they share."""
    out.mkdir(parents=True, exist_ok=True)
    write_pictures(out, logo)
    for px in sizes:
        (out / f'pc-{px}.txt').write_text(theme_text(px))
