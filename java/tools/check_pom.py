"""Check Maven Central metadata without Maven or network access."""
from pathlib import Path
import re
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[2]
project = ET.parse(root / 'java/pom.xml').getroot()
ns = {'m': 'http://maven.apache.org/POM/4.0.0'}


def value(path):
    """Read one required, nonempty Maven element."""
    text = project.findtext('/'.join('m:' + part for part in path.split('/')), namespaces=ns)
    assert text and text.strip(), f'missing Maven field: {path}'
    return text.strip()


version = re.search(r'^version = "([^"]+)"', (root / 'Cargo.toml').read_text(), re.M)
assert version is not None
assert value('version') == version.group(1)
assert value('groupId') == 'com.ricemath'
assert value('artifactId') == 'ricemath-numconv'
assert value('url') == 'https://ricemath.com'
for field in ('modelVersion', 'name', 'description', 'developers/developer/id',
              'developers/developer/name', 'developers/developer/url',
              'scm/connection', 'scm/developerConnection', 'scm/url'):
    value(field)
licenses = project.findall('m:licenses/m:license', ns)
assert {item.findtext('m:name', namespaces=ns) for item in licenses} == {'MIT', 'Apache-2.0'}
assert all(item.findtext('m:url', namespaces=ns) for item in licenses)
assert not project.findall('.//m:dependency', ns), 'the Java jar must have no dependency'
plugins = {item.findtext('m:artifactId', namespaces=ns): item
           for item in project.findall('m:build/m:plugins/m:plugin', ns)}
for plugin, goal in [('maven-source-plugin', 'jar-no-fork'), ('maven-javadoc-plugin', 'jar')]:
    assert plugin in plugins
    assert goal in [item.text for item in plugins[plugin].findall('.//m:goal', ns)]
print('Java POM metadata and Cargo version PASS')
