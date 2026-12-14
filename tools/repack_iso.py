#!/usr/bin/env python3
"""Repack a prebuilt LineageOS-PC ISO with extra files injected into system.img.

This is the lightweight path used for engine/model testing: take the official
microG (or GAPPS) ISO, grow its ext4 system image, drop files in with debugfs,
and rewrite the ISO keeping the original boot entries (xorriso replay).
No AOSP compilation happens here; for code changes in framework/HAL/kernel
you still need a full source build (see docs/GORSEL_VARLIK_PLANI.md).

Usage:
  repack_iso.py --base lineage-pc-microg.iso --out aitroid-test.iso \
      --add ./mnn-llm:/system/bin/aitroid-mnn-llm \
      --add ./model/llm.mnn:/system/etc/aitroid/model/llm.mnn \
      --chmod /system/bin/aitroid-mnn-llm:0100755 \
      [--grow-mb 1600] [--workdir /tmp/repack]
"""
import argparse, os, shutil, subprocess, sys, tempfile

def tool(name, env_override=None):
    if env_override and os.path.exists(env_override):
        return env_override
    p = shutil.which(name)
    if p:
        return p
    for cand in (f"/tmp/opencode/tools/usr/sbin/{name}", f"/tmp/opencode/tools/usr/bin/{name}",
                 f"tools/{name}"):
        if os.path.exists(cand):
            return cand
    sys.exit(f"araç bulunamadı: {name} (PATH veya ilgili env değişkeni ile göster)")

def run(cmd, **kw):
    print("+", " ".join(cmd))
    subprocess.run(cmd, check=True, **kw)

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--base", required=True, help="kaynak ISO (örn. upstream microG ISO)")
    ap.add_argument("--out", required=True, help="çıkış ISO")
    ap.add_argument("--add", action="append", default=[], metavar="SRC:DEST",
                    help="enjekte edilecek dosya (tekrarlanabilir)")
    ap.add_argument("--chmod", action="append", default=[], metavar="DEST:MODE",
                    help="dosya modu ayarla, ör. /system/bin/x:0100755 (tekrarlanabilir)")
    ap.add_argument("--grow-mb", type=int, default=1600, help="system.img büyütme (MB)")
    ap.add_argument("--workdir", default=None)
    a = ap.parse_args()

    xorriso = tool("xorriso")
    # e2fsprogs, çıkarılmış ağaçta olabilir; LD_LIBRARY_PATH ile çalıştırılır.
    for cand in ("/tmp/opencode/tools/usr/sbin/debugfs",):
        if os.path.exists(cand):
            debugfs = cand; break
    else:
        debugfs = tool("debugfs")
    resize2fs = debugfs.replace("debugfs", "resize2fs")
    e2env = dict(os.environ, LD_LIBRARY_PATH="/tmp/opencode/tools/usr/lib/x86_64-linux-gnu:" + os.environ.get("LD_LIBRARY_PATH", ""))

    work = a.workdir or tempfile.mkdtemp(prefix="aitroid-repack-")
    os.makedirs(work, exist_ok=True)
    img = os.path.join(work, "system.img")

    run([xorriso, "-osirrox", "on", "-indev", a.base, "-extract", "/lineage/system.img", img, "-overwrite"])
    os.chmod(img, 0o644)
    if a.grow_mb > 0:
        run(["truncate", "-s", f"+{a.grow_mb}M", img])
        run([resize2fs, img], env=e2env)

    cmds = []
    for spec in a.add:
        src, dest = spec.split(":", 1)
        if not dest.startswith("/"):
            sys.exit(f"hedef mutlak yol olmalı: {spec}")
        parent = os.path.dirname(dest)
        # debugfs mkdir tek tek; var olan dizinler hata verir ama devam eder.
        parts = parent.strip("/").split("/")
        cur = ""
        for part in parts:
            cur += "/" + part
            cmds.append(f"mkdir {cur}")
        cmds.append(f"write {os.path.abspath(src)} {dest}")
    for spec in a.chmod:
        dest, mode = spec.rsplit(":", 1)
        cmds.append(f"sif {dest} mode {mode}")
    cmdf = os.path.join(work, "debugfs.cmd")
    open(cmdf, "w").write("\n".join(cmds) + "\n")
    run([debugfs, "-w", "-f", cmdf, img], env=e2env)

    run([xorriso, "-indev", a.base, "-outdev", a.out, "-boot_image", "any", "replay",
         "-map", img, "/lineage/system.img", "-overwrite"])
    print("bitti:", a.out, os.path.getsize(a.out), "byte; çalışma dizini:", work)

if __name__ == "__main__":
    main()
