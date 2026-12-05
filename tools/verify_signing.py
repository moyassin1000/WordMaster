"""Verify both release outputs against the pinned certificate before publishing."""
from pathlib import Path
import os
import re
import shutil
import subprocess

pin=os.environ["WM_SIGN_SHA256"]
apk=Path("build/app/outputs/flutter-apk/app-release.apk")
aab=Path("build/app/outputs/bundle/release/app-release.aab")
sdk=Path(os.environ.get("ANDROID_HOME") or os.environ["ANDROID_SDK_ROOT"])
tools=sorted(sdk.glob("build-tools/*/apksigner"),key=lambda p:tuple(int(x) for x in re.findall(r"\d+",p.parent.name)),reverse=True)
if not tools:raise SystemExit("Android apksigner missing")
def check(args):
    return subprocess.check_output(args,stderr=subprocess.STDOUT,text=True,env={**os.environ,"LC_ALL":"C"})
def fingerprints(text,pattern):
    return {x.replace(":","").lower() for x in re.findall(pattern,text,re.I|re.M)}
a=check([str(tools[0]),"verify","--verbose","--print-certs",str(apk)])
if fingerprints(a,r"Signer #\d+ certificate SHA-256 digest:\s*([a-f0-9:]+)")!={pin}:
    raise SystemExit("APK certificate does not match the pinned key")
check(["jarsigner","-verify",str(aab)])
b=check(["keytool","-printcert","-jarfile",str(aab)])
if fingerprints(b,r"SHA256:\s*([a-f0-9:]+)")!={pin}:
    raise SystemExit("AAB certificate does not match the pinned key")
out=Path("signed-output");out.mkdir(exist_ok=True)
shutil.copyfile(apk,out/"WordMaster-release.apk")
shutil.copyfile(aab,out/"WordMaster-release.aab")
(out/"certificate-sha256.txt").write_text(pin+"\n")
print("APK and AAB verified against pinned certificate: "+pin)
