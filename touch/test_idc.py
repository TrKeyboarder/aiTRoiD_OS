"""QEMU's usb-tablet and virtio-tablet-pci become touch screens through their IDC file."""

import unittest
from pathlib import Path

ROOT = Path(__file__).parent
IDC = (ROOT / "idc" / "QEMU_Tablet.idc").read_text()
DEVICE_MK = (ROOT.parent / "device.mk").read_text()


class QemuTabletIdcTest(unittest.TestCase):
    def test_is_a_touch_screen_with_the_primary_button_as_touch(self):
        for line in ("touch.deviceType = touchScreen", "touch.emulateTouch = 1",
                     "touch.orientationAware = 1", "device.internal = 1"):
            with self.subTest(line=line):
                self.assertIn(line, IDC)

    def test_installed_under_every_name_android_can_see(self):
        # Android's IDC lookup uses the canonical device name (spaces become underscores), or the
        # vendor/product ID. QEMU's USB mouse, tablet and keyboard all report 0627:0001, so vendor/
        # product is only usable for the virtio tablet (0627:0003).
        for name in ("QEMU_USB_Tablet.idc", "QEMU_QEMU_USB_Tablet.idc", "QEMU_Virtio_Tablet.idc",
                     "Vendor_0627_Product_0003.idc"):
            with self.subTest(name=name):
                self.assertIn(
                    "device/pc/pc_x86_64/touch/idc/QEMU_Tablet.idc:"
                    f"$(TARGET_COPY_OUT_VENDOR)/usr/idc/{name}",
                    DEVICE_MK)


if __name__ == "__main__":
    unittest.main()
