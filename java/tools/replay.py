"""Run the Java replay against the assembled jar on each runner."""
import os
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[2]
jars = list((root / 'java/target').glob('ricemath-numconv-*.jar'))
jars = [jar for jar in jars if not jar.name.endswith(('-sources.jar', '-javadoc.jar'))]
assert len(jars) == 1, jars
classes = root / 'target/java/replay'
classes.mkdir(parents=True, exist_ok=True)
subprocess.run(['javac', '-Xlint:all', '-Werror', '--release', '22', '-cp', str(jars[0]),
                '-d', str(classes), *map(str, (root / 'java/src/test/java').rglob('*.java'))],
               check=True, timeout=30)
environment = {key: value for key, value in os.environ.items() if key not in {
    'RICEMATH_NUMCONV_LIB', 'LD_LIBRARY_PATH', 'DYLD_LIBRARY_PATH', 'JAVA_TOOL_OPTIONS',
    'JDK_JAVA_OPTIONS', '_JAVA_OPTIONS'}}
with tempfile.TemporaryDirectory() as directory:
    command = ['java', '--enable-native-access=ALL-UNNAMED', '-Djava.library.path=',
               '-Djava.io.tmpdir=' + directory, '-cp', os.pathsep.join(map(str, [jars[0], classes]))]
    subprocess.run([*command, 'com.ricemath.numconv.NumconvTests', str(root)],
                   env=environment, check=True, timeout=45)
    assert not list(Path(directory).iterdir()), 'temporary library remains after exit'
    subprocess.run([*command, 'com.ricemath.numconv.LoaderTests'],
                   env=environment, check=True, timeout=10)
print('Java jar replay and cleanup PASS')
