#!/usr/bin/env python3
import struct
import sys
import uuid
import zlib
from pathlib import Path

DISK_SECTORS = 7569408
SECTOR = 512
ENTRY_COUNT = 16
ENTRY_SIZE = 128
ENTRIES_SECTORS = 32
FIRST_USABLE = 34
LAST_USABLE = DISK_SECTORS - 1 - (ENTRIES_SECTORS + 1)

DISK_GUID = "db708acf-2e04-8de2-bafe-30c9b26444c5"

# name, start_lba, end_lba, type_guid, partition_guid
PARTITIONS = [
    ("cdt", 34, 37, "a19f205f-ccd8-4b6d-8f1e-2d9bc24cffb1", "18285060-b8c8-7cf7-2823-fd5dd2956b88"),
    ("sbl1", 38, 1061, "dea0ba2c-cbdd-4805-b4f9-f428251c3e98", "534641ab-51f1-f296-cf79-26e9c92e9002"),
    ("rpm", 1062, 2085, "098df793-d712-413d-9d4e-89d711772228", "4cd3470f-02ef-5e92-c4f4-14bb5251e8f1"),
    ("tz", 2086, 4133, "a053aa7f-40b8-4b1c-ba08-2f68ac71a4f4", "0929ef2f-5cbe-b222-9aff-64578c4e1feb"),
    ("hyp", 4134, 5157, "e1a6a689-0c8d-4cc6-b4e8-55a4320fbd8a", "bf2ea2b6-9f32-b528-99bb-c856cd988976"),
    ("sec", 5158, 5189, "303e6ac3-af15-4c54-9e9b-d9a8fbecf401", "db68eec7-4c13-bc28-f720-2241bb41d057"),
    ("modemst1", 5190, 9285, "ebbeadaf-22c9-e33b-8f5d-0e81686a68cb", "f4c8387d-6628-200b-82cc-16025907d272"),
    ("modemst2", 9286, 13381, "0a288b1f-22c9-e33b-8f5d-0e81686a68cb", "45ba3e2a-d277-68a3-4a11-748d8ef623af"),
    ("fsc", 13382, 13383, "57b90a16-22c9-e33b-8f5d-0e81686a68cb", "28fa1c81-5b9f-3a57-290b-e8ca46eb0055"),
    ("fsg", 13384, 17479, "638ff8e2-22c9-e33b-8f5d-0e81686a68cb", "0d6c74b1-89bd-841e-4b2e-b7b23246967b"),
    ("devinfo", 17480, 19527, "1b81e7e6-f50d-419b-a739-2aeef8da3335", "8b46880a-3de7-53e5-1e74-4602f82e1993"),
    ("aboot", 19528, 21575, "400ffdcd-22e0-47e7-9a23-f16ed9382388", "2432ce91-198e-589b-5d6c-1e2953615a38"),
    ("boot", 21576, 29767, "20117f86-e985-4357-b9ee-374bc1d8487d", "80780b1d-0fe1-27d3-23e4-9244e62f8c46"),
    ("rootfs", 29768, 7569374, "97d7b011-54da-4835-b3c4-917ad6e73d74", "a7ab80e8-e9d1-e8cd-f157-93f69b1d141e"),
]


def build_entries():
    buf = bytearray(ENTRY_COUNT * ENTRY_SIZE)
    for i, (name, start, end, tguid, pguid) in enumerate(PARTITIONS):
        off = i * ENTRY_SIZE
        struct.pack_into("<16s16sQQQ", buf, off,
                         uuid.UUID(tguid).bytes_le,
                         uuid.UUID(pguid).bytes_le,
                         start, end, 0)
        encoded = name.encode("utf-16-le")
        buf[off + 56:off + 56 + len(encoded)] = encoded
    return bytes(buf)


def build_header(entries_crc, entries_lba, my_lba, alt_lba):
    hdr = bytearray(SECTOR)
    struct.pack_into(
        "<8sIIIIQQQQ16sQIII",
        hdr, 0,
        b"EFI PART", 0x00010000, 92, 0, 0,
        my_lba, alt_lba, FIRST_USABLE, LAST_USABLE,
        uuid.UUID(DISK_GUID).bytes_le,
        entries_lba, ENTRY_COUNT, ENTRY_SIZE, entries_crc,
    )
    crc = zlib.crc32(hdr[:92]) & 0xFFFFFFFF
    struct.pack_into("<I", hdr, 16, crc)
    return bytes(hdr)


def build_primary():
    entries = build_entries()
    ecrc = zlib.crc32(entries) & 0xFFFFFFFF
    mbr = bytearray(SECTOR)
    struct.pack_into("<B3sB3sII", mbr, 0, 0, b"\0\0\0", 0, b"\0\0\0", 0, 0)
    struct.pack_into("<B3sB3sII", mbr, 446, 0, b"\0\0\0", 0xEE, b"\xff\xff\xff", 1, DISK_SECTORS - 1)
    mbr[510:512] = b"\x55\xaa"
    primary_entries_lba = 2
    backup_entries_lba = LAST_USABLE + 1
    backup_header_lba = DISK_SECTORS - 1
    hdr = build_header(ecrc, primary_entries_lba, 1, backup_header_lba)
    return bytes(mbr) + hdr + entries.ljust(ENTRIES_SECTORS * SECTOR, b"\0")


def build_backup():
    entries = build_entries()
    ecrc = zlib.crc32(entries) & 0xFFFFFFFF
    backup_entries_lba = LAST_USABLE + 1
    backup_header_lba = DISK_SECTORS - 1
    hdr = build_header(ecrc, backup_entries_lba, backup_header_lba, 1)
    return entries.ljust(ENTRIES_SECTORS * SECTOR, b"\0") + hdr


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    out.mkdir(parents=True, exist_ok=True)

    (out / "gpt-primary.bin").write_bytes(build_primary())
    (out / "gpt-backup.bin").write_bytes(build_backup())

    lines = [f"disk sectors {DISK_SECTORS}  usable {FIRST_USABLE}..{LAST_USABLE}", ""]
    lines.append(f"{'name':10s} {'start':>9s} {'end':>9s} {'sectors':>9s} {'size':>10s}")
    for name, start, end, _t, _p in PARTITIONS:
        sectors = end - start + 1
        lines.append(f"{name:10s} {start:9d} {end:9d} {sectors:9d} {sectors * 512 / 1024 / 1024:9.1f}M")
    (out / "layout.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    print()
    print(f"gpt-primary.bin {(out / 'gpt-primary.bin').stat().st_size} B")
    print(f"gpt-backup.bin  {(out / 'gpt-backup.bin').stat().st_size} B")


if __name__ == "__main__":
    main()
