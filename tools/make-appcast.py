"""Package a release and sign both the DMG and the Sparkle feed."""
import email.utils
import os
from pathlib import Path
import plistlib
import re
import subprocess
import tempfile
from xml.sax.saxutils import escape, quoteattr

os.chdir(Path(__file__).resolve().parent.parent)
app = Path("build/release/Wi-Fi 自動登入.app")
info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
if info != plistlib.loads(Path("Info.plist").read_bytes()):
    raise SystemExit("版本或更新設定已變動，請重新建置。")
version = info["CFBundleShortVersionString"]
build = info["CFBundleVersion"]
account = info["CFBundleIdentifier"]
sign = ["Vendor/Sparkle/bin/sign_update", "--account", account]
# 每版都要用同一張憑證。換掉的話，使用者更新後要重新允許權限。
CERTIFICATE = b"4f6350e4d3153487692c9d5f72e1555495aac45f"
if b'certificate leaf = H"' + CERTIFICATE + b'"' not in subprocess.check_output(
    ["codesign", "-d", "-r-", app], stderr=subprocess.STDOUT
):
    raise SystemExit("請以 ./build.sh --release 建置公開版。")
key = subprocess.check_output(
    ["Vendor/Sparkle/bin/generate_keys", "--account", account, "-p"], text=True
).strip()
if key != info["SUPublicEDKey"]:
    raise SystemExit("鑰匙圈中的公鑰和 App 不符，停止簽署。")

def release_notes(path):
    text = Path(path).read_text(encoding="utf-8")
    match = re.search(r"^## " + re.escape(version) + r" — [^\n]+\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    if not match or not match[1].strip():
        raise SystemExit(f"{path} 缺少 {version} 更新紀錄")
    return escape(re.sub(r"^- ", "• ", match[1].strip().replace("**", ""), flags=re.M))


base = info["SUFeedURL"].removesuffix("/latest/download/appcast.xml")
url = f"{base}/download/v{version}/WiFiAutoLogin.dmg"
with tempfile.TemporaryDirectory(dir="build") as work:
    archive = Path(work) / "WiFiAutoLogin.dmg"
    feed = Path(work) / "appcast.xml"
    subprocess.run(["bash", "tools/make-dmg.sh", archive], check=True)
    signature = subprocess.check_output(sign + ["-p", archive], text=True).strip()
    subprocess.run(sign + ["--verify", archive, signature], check=True)
    feed.write_text(f'''<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Wi-Fi 自動登入</title>
    <item>
      <title>Wi-Fi 自動登入 {escape(version)}</title>
      <pubDate>{email.utils.formatdate()}</pubDate>
      <sparkle:version>{escape(build)}</sparkle:version>
      <sparkle:shortVersionString>{escape(version)}</sparkle:shortVersionString>
      <sparkle:bundleIdentifier>{escape(account)}</sparkle:bundleIdentifier>
      <sparkle:minimumSystemVersion>{escape(info["LSMinimumSystemVersion"])}</sparkle:minimumSystemVersion>
      <sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>
      <description xml:lang="en" sparkle:format="plain-text">{release_notes("CHANGELOG.en.md")}</description>
      <description xml:lang="zh-Hant" sparkle:format="plain-text">{release_notes("CHANGELOG.md")}</description>
      <enclosure url={quoteattr(url)} length="{archive.stat().st_size}" type="application/octet-stream" sparkle:edSignature={quoteattr(signature)}/>
    </item>
  </channel>
</rss>
''', encoding="utf-8")
    subprocess.run(sign + [feed], check=True)
    subprocess.run(sign + ["--verify", feed], check=True)
    for path in (archive, feed):
        path.replace(Path("build") / path.name)
print(f"WiFiAutoLogin {version} ({build}) · {url}")
