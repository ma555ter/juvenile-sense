import subprocess
from pathlib import Path
from setuptools import setup
from setuptools.command.build_py import build_py

class BuildNasmLib(build_py):
    def run(self):
        subprocess.check_call(["make", "lib"])
        src_so = Path("build/libjuvenile_sense.so")
        dst_dir = Path(self.build_lib) / "juvenile_sense"
        dst_dir.mkdir(parents=True, exist_ok=True)
        if src_so.exists():
            (dst_dir / "libjuvenile_sense.so").write_bytes(src_so.read_bytes())
        super().run()

setup(
    name="juvenile-sense",
    version="0.2.0",
    packages=["juvenile_sense"],
    package_dir={"juvenile_sense": "python"},
    package_data={"juvenile_sense": ["libjuvenile_sense.so"]},
    cmdclass={"build_py": BuildNasmLib},
)
