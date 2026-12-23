"""Publish the verified Maven bundle through the Central Portal API."""
import base64
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
import zipfile
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[2]
ns = {'m': 'http://maven.apache.org/POM/4.0.0'}
version = ET.parse(root / 'java/pom.xml').getroot().findtext('m:version', namespaces=ns)
assert version and os.environ['GITHUB_REF_NAME'] == 'v' + version, 'tag must match the POM version'
name = 'ricemath-numconv-' + version
repository = 'https://repo.maven.apache.org/maven2/com/ricemath/ricemath-numconv/'
try:
    with urllib.request.urlopen(repository + version + '/' + name + '.pom', timeout=30):
        print(version + ' is already on Maven Central; no publication needed')
        raise SystemExit(0)
except urllib.error.HTTPError as error:
    if error.code != 404:
        raise

required = ('CENTRAL_USERNAME', 'CENTRAL_PASSWORD', 'MAVEN_GPG_PRIVATE_KEY', 'MAVEN_GPG_PASSPHRASE')
if any(not os.environ.get(key) for key in required):
    raise SystemExit('Maven Central secrets are not set: ' + ', '.join(required))

credentials = os.environ['CENTRAL_USERNAME'] + ':' + os.environ['CENTRAL_PASSWORD']
authorization = 'Bearer ' + base64.b64encode(credentials.encode()).decode()
portal = 'https://central.sonatype.com/api/v1/publisher/'
with tempfile.TemporaryDirectory() as directory:
    work = Path(directory)
    home = work / 'gpg'
    home.mkdir(mode=0o700)
    gpg = ['gpg', '--homedir', str(home), '--batch', '--no-tty']
    subprocess.run([*gpg, '--import'], input=os.environ['MAVEN_GPG_PRIVATE_KEY'].encode(),
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=30)
    files = [root / 'java/target' / (name + suffix)
             for suffix in ('.jar', '-sources.jar', '-javadoc.jar')]
    pom = work / (name + '.pom')
    pom.write_bytes((root / 'java/pom.xml').read_bytes())
    files.append(pom)
    bundle = work / 'bundle.zip'
    with zipfile.ZipFile(bundle, 'w', zipfile.ZIP_DEFLATED) as archive:
        prefix = 'com/ricemath/ricemath-numconv/' + version + '/'
        for file in files:
            signature = work / (file.name + '.asc')
            subprocess.run([*gpg, '--pinentry-mode', 'loopback', '--passphrase-fd', '0',
                            '--armor', '--detach-sign', '--output', str(signature), str(file)],
                           input=os.environ['MAVEN_GPG_PASSPHRASE'].encode(),
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=30)
            for item in (file, signature):
                data = item.read_bytes()
                archive.writestr(prefix + item.name, data)
                for algorithm in ('md5', 'sha1'):
                    digest = hashlib.new(algorithm, data, usedforsecurity=False).hexdigest()
                    archive.writestr(prefix + item.name + '.' + algorithm, digest)
    boundary = uuid.uuid4().hex
    payload = (f'--{boundary}\r\nContent-Disposition: form-data; name="bundle"; '
               'filename="bundle.zip"\r\nContent-Type: application/zip\r\n\r\n').encode()
    payload += bundle.read_bytes() + f'\r\n--{boundary}--\r\n'.encode()
    query = urllib.parse.urlencode({'name': name, 'publishingType': 'AUTOMATIC'})
    request = urllib.request.Request(portal + 'upload?' + query, data=payload,
        headers={'Authorization': authorization, 'Content-Type': 'multipart/form-data; boundary=' + boundary})
    with urllib.request.urlopen(request, timeout=120) as response:
        deployment = response.read().decode().strip().strip('"')
    for _ in range(40):
        request = urllib.request.Request(portal + 'status?id=' + urllib.parse.quote(deployment),
                                        data=b'', headers={'Authorization': authorization})
        with urllib.request.urlopen(request, timeout=30) as response:
            state = json.load(response)['deploymentState']
        if state == 'PUBLISHED':
            print('Maven Central publication PASS: ' + version)
            break
        if state == 'FAILED':
            raise SystemExit('Maven Central validation failed; inspect the deployment in the Central Portal')
        time.sleep(30)
    else:
        raise SystemExit('Maven Central publication did not finish within 20 minutes')
