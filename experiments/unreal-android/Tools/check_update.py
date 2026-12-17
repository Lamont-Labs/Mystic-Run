"""Read-only APK identity gate. Passing this is not a release approval."""
import re
import subprocess
import sys
from pathlib import Path
expected_package="com.lamontlabs.knightgargoylewitch.dev"
expected_cert="8ccd240d320a0ac8568581d5c7e005538033681d8b882058d673c80719dfd859"
def metadata(build_tools, apk):
    signer=subprocess.check_output([str(build_tools/"apksigner"),"verify","--print-certs",str(apk)],text=True)
    info=subprocess.check_output([str(build_tools/"aapt"),"dump","badging",str(apk)],text=True)
    cert=re.findall(r"Signer #\d+ certificate SHA-256 digest: ([a-fA-F0-9:]+)",signer)
    pkg,version=re.search(r"package: name='([^']+)' versionCode='(\d+)'",info).groups()
    return pkg,int(version),[c.lower().replace(":","") for c in cert]
def verify(base, candidate):
    if base[0]!=expected_package or candidate[0]!=expected_package: raise ValueError("wrong application ID")
    if base[2]!=[expected_cert] or candidate[2]!=[expected_cert]: raise ValueError("wrong signing certificate")
    if base[1]<2015 or candidate[1]<=base[1]: raise ValueError("version code must increase from verified baseline")
if __name__=="__main__":
    if len(sys.argv)!=4: sys.exit("usage: check_update.py ANDROID_BUILD_TOOLS BASELINE_APK CANDIDATE_APK")
    sdk, base, candidate=map(Path,sys.argv[1:])
    verify(metadata(sdk,base),metadata(sdk,candidate))
    subprocess.run([str(sdk/"zipalign"),"-c","-P","16","-v","4",str(candidate)],check=True)
    print("Package, original signer, version increment and 16 KB ZIP alignment verified. Install and save QA still required.")
