#!/usr/bin/env python3
"""
Node.js Binary Patcher for WSL1

This script patches the Node.js binary to fix page size compatibility
issues on WSL1 (which uses 4KB pages instead of the 64KB pages that
modern Node.js binaries expect).

Usage:
    python3 patch-node.py <source_binary> <output_binary>

Args:
    source_binary: Path to the original Node.js binary
    output_binary: Path where the patched binary will be written
"""

import struct
import sys
import os
import shutil


def patch_elf_alignment(filename):
    """Patch ELF binary PT_LOAD segments to use 4KB alignment for WSL1."""
    with open(filename, 'r+b') as f:
        # Read ELF Header (EHDR)
        data = f.read(64)
        # Check Magic
        if data[:4] != b'\x7fELF':
            print("Not an ELF file.")
            return False

        # Get offset of Program Header Table (e_phoff)
        # 64-bit ELF: e_phoff is at offset 32 (8 bytes)
        e_phoff = struct.unpack('<Q', data[32:40])[0]
        # Get size of one PH entry (e_phentsize) at offset 54 (2 bytes)
        e_phentsize = struct.unpack('<H', data[54:56])[0]
        # Get number of PH entries (e_phnum) at offset 56 (2 bytes)
        e_phnum = struct.unpack('<H', data[56:58])[0]

        print(f"PH Table Offset: {e_phoff}, Entry Size: {e_phentsize}, Number of Entries: {e_phnum}")

        # Iterate through Program Headers
        patched = False
        for i in range(e_phnum):
            f.seek(e_phoff + (i * e_phentsize))
            ph_data = f.read(e_phentsize)

            # 64-bit Program Header structure:
            # p_type (4), p_flags (4), p_offset (8), p_vaddr (8), p_paddr (8),
            # p_filesz (8), p_memsz (8), p_align (8)
            p_type = struct.unpack('<I', ph_data[0:4])[0]

            if p_type == 1: # PT_LOAD
                p_align = struct.unpack('<Q', ph_data[48:56])[0]

                if p_align > 0x1000:
                    print(f"Segment {i}: Found PT_LOAD with p_align {hex(p_align)}")
                    # Seek to p_align position in this entry
                    f.seek(e_phoff + (i * e_phentsize) + 48)
                    f.write(struct.pack('<Q', 0x1000))
                    print(f"  -> Patched p_align to 0x1000")
                    patched = True
                else:
                    print(f"Segment {i}: PT_LOAD already has p_align {hex(p_align)}")

        if patched:
            print("\nPatching complete.")
        else:
            print("\nNo segments needed patching.")
        return True


def main():
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} <source_binary> <output_binary>", file=sys.stderr)
        sys.exit(1)

    source_path = sys.argv[1]
    output_path = sys.argv[2]

    if not os.path.exists(source_path):
        print(f"ERROR: Source binary not found: {source_path}", file=sys.stderr)
        sys.exit(1)

    if not os.access(source_path, os.R_OK):
        print(f"ERROR: Cannot read source binary: {source_path}", file=sys.stderr)
        sys.exit(1)

    try:
        # Copy the source to output first
        print(f"Copying {source_path} -> {output_path}")
        shutil.copy2(source_path, output_path)

        # Then patch the output file in-place
        if patch_elf_alignment(output_path):
            print("Patching completed successfully.")
            sys.exit(0)
        else:
            print("ERROR: Patching failed.", file=sys.stderr)
            sys.exit(1)
    except Exception as e:
        print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
