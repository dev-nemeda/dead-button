"""Static ELF compatibility checks, not 16KB device/runtime evidence."""
import importlib.util
from pathlib import Path
import struct
import tempfile
import unittest
import zipfile


class ElfAlignmentTest(unittest.TestCase):
    def setUp(self):
        path = Path(__file__).with_name('check_elf_alignment.py')
        self.assertTrue(path.exists(), 'ELF alignment checker is missing')
        spec = importlib.util.spec_from_file_location('alignment', path)
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)

    def elf(self, alignment):
        data = bytearray(120)
        data[:6] = b'\x7fELF\x02\x01'
        struct.pack_into('<Q', data, 32, 64)
        struct.pack_into('<HH', data, 54, 56, 1)
        struct.pack_into('<I', data, 64, 1)
        struct.pack_into('<Q', data, 64 + 48, alignment)
        return bytes(data)

    def bundle(self, data, name='base/lib/arm64-v8a/libfixture.so'):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        path = Path(directory.name) / 'fixture.aab'
        with zipfile.ZipFile(path, 'w') as archive:
            archive.writestr(name, data)
        return path

    def test_16kb_load_segments_pass(self):
        issues, observed = self.module.inspect_bundle(self.bundle(self.elf(16384)))
        self.assertEqual(issues, [])
        self.assertEqual(observed, {'base/lib/arm64-v8a/libfixture.so': [16384]})

    def test_4kb_native_segments_fail(self):
        issues, _ = self.module.inspect_bundle(self.bundle(self.elf(4096)))
        self.assertTrue(any('16384' in issue for issue in issues))

    def test_malformed_elf_and_missing_native_libraries_fail(self):
        self.assertTrue(self.module.inspect_bundle(self.bundle(b'not ELF'))[0])
        self.assertTrue(self.module.inspect_bundle(self.bundle(b'asset', 'base/assets/file'))[0])


if __name__ == '__main__':
    unittest.main()
