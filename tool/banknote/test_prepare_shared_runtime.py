import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from zipfile import ZipFile
import prepare_shared_runtime as tool

class SharedRuntimeTest(unittest.TestCase):
    def test_verified_core_removed_jni_and_licenses_retained(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            ort, sherpa, result = root / "ort.zip", root / "voice.aar", root / "java.aar"
            for archive, java in [(ort, True), (sherpa, False)]:
                with ZipFile(archive, "w") as z:
                    for abi in tool.ABIS:
                        z.writestr(f"jni/{abi}/libonnxruntime.so", b"matching core")
                        if java: z.writestr(f"jni/{abi}/libonnxruntime4j_jni.so", b"java JNI")
                    if java: z.writestr("classes.jar", b"classes")
            license_path, notices = root / "LICENSE", root / "NOTICES"
            license_path.write_text("MIT License test fixture")
            notices.write_text("Third party test fixture")
            with patch.object(tool, "ORT_SHA", tool.sha(ort.read_bytes())), patch.object(tool, "SHERPA_SHA", tool.sha(sherpa.read_bytes())):
                tool.prepare(ort, sherpa, result, license_path, notices)
                with ZipFile(result) as z:
                    self.assertIn("classes.jar", z.namelist())
                    self.assertIn("META-INF/LICENSE-onnxruntime", z.namelist())
                    self.assertNotIn("jni/arm64-v8a/libonnxruntime.so", z.namelist())
                    self.assertIn("jni/arm64-v8a/libonnxruntime4j_jni.so", z.namelist())
                with ZipFile(sherpa, "a") as z: z.writestr("tampered", b"changed")
                with self.assertRaisesRegex(ValueError, "checksum"):
                    tool.prepare(ort, sherpa, result, license_path, notices)
                with ZipFile(sherpa, "w") as z:
                    for abi in tool.ABIS:
                        z.writestr(f"jni/{abi}/libonnxruntime.so", b"different core")
                with patch.object(tool, "SHERPA_SHA", tool.sha(sherpa.read_bytes())):
                    with self.assertRaisesRegex(ValueError, "Shared core differs"):
                        tool.prepare(ort, sherpa, result, license_path, notices)

if __name__ == "__main__": unittest.main()
