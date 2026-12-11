import pathlib
p = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = p.read_text()
t = t.replace('<manifest xmlns:android=', '<manifest xmlns:tools="http://schemas.android.com/tools" xmlns:android=')
for perm in [
  'android.permission.FOREGROUND_SERVICE',
  'android.permission.FOREGROUND_SERVICE_SPECIAL_USE',
  'android.permission.FOREGROUND_SERVICE_DATA_SYNC',
  'android.permission.FOREGROUND_SERVICE_CONNECTED_DEVICE',
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.RECEIVE_BOOT_COMPLETED',
]:
    tag = f'<uses-permission android:name="{perm}" />'
    if perm not in t:
        t = t.replace('<application', tag + '\n    <application', 1)
if 'V2rayVPNService' not in t:
    svc = '<service android:name="dev.amirzr.flutter_v2ray_client.v2ray.services.V2rayVPNService" android:exported="true" android:foregroundServiceType="connectedDevice|dataSync" tools:replace="android:foregroundServiceType"><intent-filter><action android:name="android.net.VpnService" /></intent-filter></service>'
    t = t.replace('</application>', '        ' + svc + '\n    </application>')
p.write_text(t)
print("Manifest patched OK")
