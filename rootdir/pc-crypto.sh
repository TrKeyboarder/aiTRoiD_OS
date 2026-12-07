#!/system/bin/sh
# Decides whether /data is encrypted (file-based encryption, FBE) on this boot (init.pc.rc, on fs, before vold and the
# framework). The answer goes to vendor.pc.crypto.state (encrypted or unsupported) and vendor.pc.crypto.type (file or none),
# which init.pc.rc copies to ro.crypto.state and ro.crypto.type; vold's fscrypt setup and the framework follow those.
#
# FBE cannot be turned on over files that already exist: vold gives /data/data, /data/misc and the other directories
# their encryption policies, and the kernel refuses a policy on a directory that is not empty (init then reboots, boot after
# boot). So the choice is made by what /data holds:
#   encrypted before        /data/unencrypted exists (init's installkey made it): stays on.
#   new                     no /data/misc yet (a new install, or new data): on, when the file system can hold encrypted files.
#   used without encryption installs from before FBE (their data was made without it): stays off, nothing is lost.
# A file system can hold encrypted files when it is ext4 with the "encrypt" feature (the installer's data.img has it) or
# f2fs with it. tmpfs (the live ISO), NTFS, FAT and the rest cannot.
log() { echo "pc-crypto: $*" > /dev/kmsg; }

decide() {
    setprop vendor.pc.crypto.state "$1"
    setprop vendor.pc.crypto.type "$2"
    log "$3"
    exit 0
}

while read -r source point type rest; do
    [ "$point" = /data ] && { data_source=$source; data_type=$type; }
done < /proc/mounts
data_device=/dev/block/${data_source##*/}

has_feature() {
    case "$data_type" in
        ext4) /system/bin/tune2fs -l "$data_device" 2>/dev/null | grep -qE '^Filesystem features:.* encrypt( |$)' ;;
        f2fs) grep -qw encrypt "/sys/fs/f2fs/${data_source##*/}/features" 2>/dev/null ;;
        *) return 1 ;;
    esac
}

[ -d /data/unencrypted ] && decide encrypted file "/data is encrypted"
[ -e /data/misc ] && decide unsupported none "/data was made without encryption and keeps its files in the clear"
has_feature || decide unsupported none "/data ($data_type) cannot hold encrypted files"
decide encrypted file "new /data on $data_type: its files are encrypted"
