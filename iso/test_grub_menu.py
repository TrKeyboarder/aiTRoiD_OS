#!/usr/bin/env python3
"""See the installed GRUB's startup menu (fonts, theme, capybara) in QEMU with OVMF, with no keys and no ISO.

  test_grub_menu.py [--size WxH] [--text-size PX] [--out DIR] [--display sdl|gtk] [--shot FILE [--wait SECONDS]]
                    [--no-run]

Builds an unsigned GRUB with the same modules, fonts and theme as the signed one (build_iso.py: the memdisk), a
small EFI system partition folder with the menu pc-installd writes for it (the host build of pc-installd:
--grub-menu), and starts it in QEMU with OVMF and Secure Boot OFF. What this shows: the layout, the colors, the icons
and how it scales. What it cannot show: whether Secure Boot lets the fonts and pictures of the memdisk load; that
needs the signed GRUB on a machine or VM with Secure Boot on (secureboot/sb_boot_test.py).

  --size WxH       the screen of the VM (default 2880x1920, the Surface Pro 9). pc-installd picks the text size from
                   it as it does on the device, unless --text-size is given (16, 24, 32 or 40).
  --shot FILE      no window: waits --wait seconds (default 8), saves the screen as a PNG and quits.
  --no-run         build the folder and print the QEMU command, start nothing.

The entries start nothing (there is no kernel): pick one to see GRUB's error, or the UEFI firmware settings.
QEMU is not started while lineage-build runs or another qemu-system is up.
"""
import argparse
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOP = HERE.parents[3]
sys.path.insert(0, str(HERE))
from build_iso import INSTALL_GRUB_MODULES, INSTALL_GRUB_PREFIX, build_font_memdisk, write_install_early_cfg  # noqa: E402

INSTALLD = TOP / 'packages/apps/PcInstaller/installd'
OVMF_DIRS = (Path('/usr/share/edk2/ovmf'), Path('/usr/share/OVMF'), Path('/usr/share/edk2-ovmf/x64'))
MENU_DIR = 'EFI/LineageOS'
ENTRY_ID = 'a1b2c3d4e5f60718'
# Two installs (the second one stands for another system: its class has an icon too) and Windows.
WINDOWS_ENTRY = ('menuentry "Windows Boot Manager" --class windows --id lineage-win {\n'
                 '    echo "Windows would start here"\n}\n')


def find_ovmf():
    for directory in OVMF_DIRS:
        code, variables = directory / 'OVMF_CODE.fd', directory / 'OVMF_VARS.fd'
        if code.exists() and variables.exists():
            return code, variables
    raise SystemExit('no OVMF_CODE.fd/OVMF_VARS.fd (dnf install edk2-ovmf)')


def build_installd():
    subprocess.run(['make', '-C', str(INSTALLD), 'build/pc-installd'], check=True, capture_output=True)
    return INSTALLD / 'build/pc-installd'


def run_text(args):
    return subprocess.run(args, check=True, capture_output=True, text=True).stdout


def write_menu(esp, installd, short_side, text_size):
    """EFI/LineageOS/{entries, boot-menu.conf, grub.cfg} as pc-installd writes them."""
    menu = esp / MENU_DIR
    (menu / 'entries').mkdir(parents=True)
    (menu / 'entries' / f'{ENTRY_ID}.cfg').write_text(
        run_text([str(installd), '--grub-entry', 'lineage', ENTRY_ID, 'Surface Pro 9 (nvme0n1p5)']))
    (menu / 'entries' / 'win.cfg').write_text(WINDOWS_ENTRY)
    (menu / 'boot-menu.conf').write_text(f'timeout=30\ntext_size={text_size}\n' if text_size else 'timeout=30\n')
    subprocess.run([str(installd), '--grub-menu', str(menu), str(short_side)], check=True)
    return menu / 'grub.cfg'


def pin_mode(cfg, size):
    """Test only: the VM has to show the size asked for, and gfxmode=auto takes the firmware's default mode."""
    cfg.write_text(cfg.read_text().replace('set gfxmode=auto', f'set gfxmode={size},auto'))


def build_grub(work, out):
    memdisk = build_font_memdisk(work)
    subprocess.run(['grub2-mkimage', '-O', 'x86_64-efi', '-p', INSTALL_GRUB_PREFIX, '-m', str(memdisk), '-c',
                    str(write_install_early_cfg(work)), '-o', str(out), *INSTALL_GRUB_MODULES], check=True)


def is_busy():
    build = subprocess.run(['systemctl', '--user', 'is-active', 'lineage-build'], capture_output=True, text=True)
    qemu = subprocess.run(['pgrep', '-x', 'qemu-system-x86'], capture_output=True)
    qemu_any = subprocess.run(['pgrep', '-f', '^qemu-system-x86_64'], capture_output=True)
    if build.stdout.strip() == 'active':
        return 'lineage-build is running'
    return 'another qemu is running' if qemu.returncode == 0 or qemu_any.returncode == 0 else ''


def qemu_command(a, esp, code, variables, monitor=None):
    kvm = ['-enable-kvm', '-cpu', 'host'] if os.access('/dev/kvm', os.W_OK) else []
    width, height = a.size.split('x')
    display = ['-display', 'none'] if a.shot else ['-display', a.display]
    return ['qemu-system-x86_64', '-machine', 'q35', *kvm, '-m', '1024',
            '-drive', f'if=pflash,format=raw,unit=0,readonly=on,file={code}',
            '-drive', f'if=pflash,format=raw,unit=1,file={variables}',
            '-drive', f'format=raw,file=fat:rw:{esp}',
            '-device', f'VGA,edid=on,xres={width},yres={height}', *display,
            *(['-monitor', f'unix:{monitor},server,nowait'] if monitor else [])]


def take_shot(monitor, ppm, seconds):
    time.sleep(seconds)
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(str(monitor))
        s.settimeout(5)
        s.recv(4096)
        s.sendall(f'screendump {ppm}\n'.encode())
        time.sleep(1)
        s.sendall(b'quit\n')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--size', default='2880x1920')
    ap.add_argument('--text-size', type=int, choices=(16, 24, 32, 40), default=0)
    ap.add_argument('--out', type=Path, default=TOP / 'out/grub-menu-test')
    ap.add_argument('--display', default='sdl')
    ap.add_argument('--shot', type=Path)
    ap.add_argument('--wait', type=int, default=8)
    ap.add_argument('--no-run', action='store_true')
    a = ap.parse_args()
    width, height = (int(n) for n in a.size.split('x'))
    code, variables = find_ovmf()
    if a.out.exists():
        shutil.rmtree(a.out)
    esp = a.out / 'esp'
    (esp / 'EFI/BOOT').mkdir(parents=True)
    with tempfile.TemporaryDirectory(prefix='grub-menu-') as tmp:
        build_grub(Path(tmp), esp / 'EFI/BOOT/BOOTX64.EFI')
    pin_mode(write_menu(esp, build_installd(), min(width, height), a.text_size), a.size)
    shutil.copy(variables, a.out / 'OVMF_VARS.fd')
    monitor = a.out / 'monitor.sock'
    cmd = qemu_command(a, esp, code, a.out / 'OVMF_VARS.fd', monitor if a.shot else None)
    print(f'menu: {esp / MENU_DIR / "grub.cfg"}')
    print(' '.join(cmd))
    if a.no_run:
        return
    busy = is_busy()
    if busy:
        raise SystemExit(f'not starting QEMU: {busy}')
    if not a.shot:
        raise SystemExit(subprocess.run(cmd).returncode)
    proc = subprocess.Popen(cmd)
    ppm = a.out / 'screen.ppm'
    try:
        take_shot(monitor, ppm, a.wait)
        proc.wait(timeout=30)
    finally:
        proc.kill()
    from PIL import Image
    Image.open(ppm).save(a.shot)
    print(f'saved {a.shot}')


if __name__ == '__main__':
    main()
