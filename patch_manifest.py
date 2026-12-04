import pathlib
p = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = p.read_text()
t = t.replace('<manifest xmlns:android=', '<manifest xmlns:tools="http://schemas.android.com/tools" xmlns:android=')
for perm in [
  'android.permission.FOREGROUND_SERVICE',
  'android.permission.FOREGROUND_SERVICE_SPECIAL_USE',
  'android.permission.FOREGROUND_SERVICE_DATA_SYNC',
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.RECEIVE_BOOT_COMPLETED',
]:
    tag = f'<uses-permission android:name="{perm}" />'
    if perm not in t:
        t = t.replace('<application', tag + '\n    <application', 1)
if 'V2rayVPNService' not in t:
    svc = '<service android:name="dev.amirzr.flutter_v2ray_client.V2rayVPNService" android:foregroundServiceType="specialUse|dataSync" tools:replace="android:foregroundServiceType" />'
    t = t.replace('</application>', '        ' + svc + '\n    </application>')
p.write_text(t)
print("Manifest patched OK")
