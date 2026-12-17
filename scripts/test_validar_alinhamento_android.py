import struct
import unittest
from validar_alinhamento_android import bundle_alignment, elf_alignments


def elf64(alignment, offset=0, vaddr=0):
    ident = b'\x7fELF' + bytes([2, 1, 1]) + bytes(9)
    header = struct.pack(
        '<HHIQQQIHHHHHH', 3, 183, 1, 0, 64, 0, 0, 64, 56, 1, 0, 0, 0)
    segment = struct.pack(
        '<IIQQQQQQ', 1, 5, offset, vaddr, 0, 0, 0, alignment)
    return ident + header + segment


class AlignmentTest(unittest.TestCase):
    def test_elf_aligned(self):
        self.assertEqual(elf_alignments(elf64(16384)), [16384])
        self.assertEqual(elf_alignments(elf64(65536)), [65536])

    def test_elf_4k_fails(self):
        with self.assertRaises(ValueError):
            elf_alignments(elf64(4096))

    def test_elf_incongruent_segment_fails(self):
        with self.assertRaises(ValueError):
            elf_alignments(elf64(16384, offset=1))

    def test_elf_truncated_fails(self):
        with self.assertRaises(ValueError):
            elf_alignments(elf64(16384)[:-1])

    def test_bundle_16k(self):
        self.assertEqual(bundle_alignment(bytes.fromhex('1206120408011002')), 16)

    def test_bundle_64k(self):
        self.assertEqual(bundle_alignment(bytes.fromhex('1206120408011003')), 64)

    def test_bundle_4k_fails(self):
        with self.assertRaises(ValueError):
            bundle_alignment(bytes.fromhex('1206120408011001'))

    def test_bundle_without_config_fails(self):
        with self.assertRaises(ValueError):
            bundle_alignment(b'')

    def test_bundle_truncated_fails(self):
        with self.assertRaises(ValueError):
            bundle_alignment(bytes.fromhex('1206120408'))


if __name__ == '__main__':
    unittest.main()
