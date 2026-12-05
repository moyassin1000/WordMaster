"""Configure stable release signing. Never generate keys in CI."""
from pathlib import Path
import base64
import hashlib
import json
import os
import re
import subprocess

def run(*args):
    return subprocess.run(args, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout

def main():
    pin=os.environ.get("WM_EXPECTED_SHA256","").strip().lower().replace(":","")
    if not re.fullmatch(r"[0-9a-f]{64}",pin):
        raise SystemExit("Missing or invalid pinned signing certificate SHA256.")
    bundle=json.loads(os.environ.get("WM_SIGNING_BUNDLE",""))
    password=bundle["password"]
    if not isinstance(password,str) or not re.fullmatch(r"[A-Za-z0-9_-]{16,128}",password):
        raise SystemExit("Invalid signing password format.")
    path=Path(os.environ["RUNNER_TEMP"])/"wordmaster-release.p12"
    path.write_bytes(base64.b64decode(bundle["keystore"],validate=True))
    path.chmod(0o600)
    os.environ["WM_SIGN_PASSWORD"]=password
    # Password is passed by environment, never as a command-line literal.
    try:
        cert=run("keytool","-exportcert","-storetype","PKCS12","-keystore",str(path),
                 "-alias","wordmaster","-storepass:env","WM_SIGN_PASSWORD")
    except subprocess.CalledProcessError:
        raise SystemExit("Cannot open signing key. Check the original backup.")
    actual=hashlib.sha256(cert).hexdigest()
    if actual!=pin:
        raise SystemExit("Signing fingerprint changed; refusing to build.")
    print("Verified certificate SHA256: "+actual)
    print("::add-mask::"+password)
    # GITHUB_ENV stays on the runner; do not upload it or the keystore.
    with open(os.environ["GITHUB_ENV"],"a",encoding="utf-8") as f:
        f.write("WM_SIGN_KEYSTORE="+str(path)+"\n")
        f.write("WM_SIGN_PASSWORD="+password+"\n")
        f.write("WM_SIGN_SHA256="+actual+"\n")
    gradle=Path("android/app/build.gradle.kts")
    text=gradle.read_text()
    marker=re.compile(r"(?m)^(\s*)buildTypes\s*\{")
    match=marker.search(text)
    debug=re.compile(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)')
    if not match or len(debug.findall(text))!=1:
        raise SystemExit("Unexpected Flutter Gradle template. Refusing debug-key fallback.")
    config='''
    signingConfigs {
        create("release") {
            storeFile = file(requireNotNull(System.getenv("WM_SIGN_KEYSTORE")))
            storePassword = requireNotNull(System.getenv("WM_SIGN_PASSWORD"))
            keyAlias = "wordmaster"
            keyPassword = requireNotNull(System.getenv("WM_SIGN_PASSWORD"))
            storeType = "PKCS12"
        }
    }
'''
    text=text[:match.start()]+config+text[match.start():]
    text=debug.sub('signingConfig = signingConfigs.getByName("release")',text)
    gradle.write_text(text)
if __name__=="__main__":
    main()
