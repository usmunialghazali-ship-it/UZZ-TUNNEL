// fix selected
import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() { runApp(UzzTunnelApp()); }

class UzzTunnelApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: HomePage());
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late V2ray v2ray;
  bool isConnected = false;
  bool isConnecting = false;
  bool _sengajaMati = false;
  String statusText = "VPN Terputus";
  List<String> links = [];
  int selected = 0;
  String pingText = "0 ms";
  String downText = "0 B/s";
  String upText = "0 B/s";
  TextEditingController importCtrl = TextEditingController();
Future<void> checkPing() async {
  try {
    final sw = Stopwatch()..start();
    final s = await Socket.connect('1.1.1.1', 80, timeout: Duration(seconds: 2));
    s.destroy();
    sw.stop();
    setState(() {
      pingText = "${sw.elapsedMilliseconds} ms";
    });
  } catch (_) {
    setState(() {
      pingText = "0 ms";
    });
  }
}
  String get currentLink => links.isEmpty ? "" : links[selected];
  String get currentName {
  if (currentLink.isEmpty) return "Belum ada config";
  return _getName(currentLink, selected);
  }
  
  String get currentInfo {
    if (currentLink.isEmpty) return "Import config dulu";
    try {
      var p = V2ray.parseFromURL(currentLink);
      return currentLink.split("://").first.toUpperCase();
    } catch (_) { return currentLink.substring(0, currentLink.length > 40 ? 40 : currentLink.length); }
  }

  @override
  void initState() {
    super.initState();
    Timer.periodic(Duration(seconds: 3), (_) {
  if (isConnected) checkPing();
});
    v2ray = V2ray(onStatusChanged: (status) {
      // status.state : connected / disconnected / connecting
      print("V2Ray status: ${status.state} up:${status.upload} down:${status.download} dur:${status.duration}");
      if (!mounted) return;
      setState(() {
        if (_sengajaMati && status.state.toString().toLowerCase().contains('connect')) return;
        String s = status.state.toString().toLowerCase();
isConnected = s.contains("connected") && !s.contains("disconnected");
isConnecting = s.contains("connecting");
        if (isConnected) {
          statusText = "VPN Terhubung";
          downText = _formatBytes(status.download);
upText = _formatBytes(status.upload);
        } else if (isConnecting) {
          statusText = "Menghubungkan...";
        } else {
          statusText = "VPN Terputus";
          downText = "0 B"; upText = "0 B";
        }
      });
    });
    _init();
  }
  String _formatBytes(num bytes) {
  if (bytes < 1024) return "${bytes.toInt()} B";
  if (bytes < 1024 * 1024) {
    return "${(bytes / 1024).toStringAsFixed(1)} KB";
  }
  if (bytes < 1024 * 1024 * 1024) {
    return "${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB";
  }
  return "${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB";
  }

  Future<void> _init() async {
    await v2ray.initialize(
      notificationIconResourceType: "mipmap",
      notificationIconResourceName: "ic_launcher",
    );
    final prefs = await SharedPreferences.getInstance();
    setState(() { links = prefs.getStringList("uzz_links") ?? []; });
  setState(() { selected = prefs.getInt("uzz_selected") ?? 0; if (selected >= links.length) selected = 0; });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("uzz_links", links);
    await prefs.setInt("uzz_selected", selected);
  }
  String _fixVlessLink(String link) {
  if (!link.startsWith("vless://")) return link;
  link = link.replaceAll("security=&", "security=none&");
  if (link.endsWith("security=")) {
    link = link + "none";
  }
  if (!link.contains("security=")) {
    link = link.replaceFirst("?", "?security=none&");
  }
  return link;
  }

  Future<void> toggleConnect() async {
  if (isConnecting) return; // biar gak ke-klik 2x
  if (isConnected) {
    _sengajaMati = true;
    setState(() { isConnected = false; isConnecting = false; statusText = "VPN Terputus"; });
    await v2ray.stopV2Ray();
    return;
  }
  if (currentLink.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Import config dulu!"))); return; }
  try {
    _sengajaMati = false;
    final parser = V2ray.parseFromURL(_fixVlessLink(currentLink));
    String rawConfig = parser.getFullConfiguration();
String newConfig = rawConfig;

if (currentLink.startsWith("vmess://")) {
  Map<String, dynamic> jsonConfig = jsonDecode(rawConfig);
  jsonConfig['mux'] = {"enabled": false, "concurrency": 8};
  jsonConfig['dns'] = {"servers": ["1.1.1.1", "8.8.8.8"]};
  newConfig = jsonEncode(jsonConfig);
}
    bool perm = await v2ray.requestPermission();
    if (!perm) { setState(() { isConnecting = false; statusText = "Izin VPN ditolak"; }); return; }
    await v2ray.startV2Ray(
      remark: parser.remark,
      config: newConfig,
      proxyOnly: false,
      bypassSubnets: [],
    );
  } catch (e) {
    setState(() { isConnecting = false; statusText = "Gagal: $e"; });
  }
  }

  void showImport() {
    showDialog(context: context, builder: (c) => AlertDialog(
      title: Text("Import Config"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: importCtrl, maxLines: 5, decoration: InputDecoration(hintText: "Tempel vless:// / vmess:// / trojan://", border: OutlineInputBorder())),
        SizedBox(height: 10),
        ElevatedButton(
  onPressed: () async {
    final data = await Clipboard.getData('text/plain');
    if (data?.text != null) importCtrl.text = data!.text!;
  },
  child: Text("Paste"),
        ),
       ],
     ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text("Batal")),
        ElevatedButton(
  onPressed: () {
    var t = importCtrl.text.trim();
    if (t.isEmpty) return;
    try {
      V2ray.parseFromURL(t);
    } catch (e) {
      if (!t.startsWith("vmess://") && !t.startsWith("vless://") && !t.startsWith("trojan://") && !t.startsWith("ss://")) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Link tidak valid")));
        return;
      }
    }
    setState(() { links.add(_fixVlessLink(t)); });
    setState(() => selected = links.length - 1);
    _save();
    importCtrl.clear();
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Server ditambahkan")));
  },
  child: Text("Import"),
),
   ]),
   );
   }
                       
void showServers() {
  showModalBottomSheet(context: context, builder: (c) {
  return Container(padding: EdgeInsets.fromLTRB(16, 16, 16, 60),
                    child: Column(
    mainAxisSize: MainAxisSize.min,
      children: [
        Text("Pilih Server ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        ...List.generate(links.length, (i) {
          String name = _getName(links[i], i);
          return ListTile(
            leading: Icon(Icons.public),
            title: Text(name),
            trailing: selected == i ? Icon(Icons.check, color: Colors.green) : Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pop(context);
              showServerDetail(i);
            },
          );
        }),
        if (links.isEmpty) Text("Belum ada config, tambah dulu"),
        SizedBox(height: 50),
      ],
    ));
  });
}

String _getName(String link, int i) {
  try {
    if (link.startsWith('vmess://')) {
      var b64 = link.substring(8);
      while (b64.length % 4 != 0) b64 += '=';
      var jsonStr = utf8.decode(base64.decode(b64));
      var ps = jsonDecode(jsonStr)['ps'];
      if (ps != null && ps.toString().isNotEmpty) return ps.toString();
    }
    if (link.contains('#')) return Uri.decodeComponent(link.split('#').last);
  } catch (_) {}
  return "Config ${i + 1}";
}
  
  void showServerDetail(int i) {
String name = _getName(links[i], i);
  showModalBottomSheet(context: context, builder: (c) {
    return Container(padding: EdgeInsets.fromLTRB(16, 16, 16, 80), child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 20),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: () async {
            if (isConnected) await v2ray.stopV2Ray();
            selected = i;
            await _save();
            String name = _getName(links[i], i);
            setState(() {});
            Navigator.pop(context);
          },
          child: Text(selected == i ? 'Server ini sudah dipilih' : 'Pilih Server ini'),
        )),
        SizedBox(height: 10),
        SizedBox(width: double.infinity, child: TextButton(
          onPressed: () {
            showDialog(context: context, builder: (_) => AlertDialog(
              title: Text('Hapus Server ini?'),
              content: Text('Config $name akan ikut terhapus.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal')),
                TextButton(onPressed: () async {
                  if (isConnected) await v2ray.stopV2Ray();
                  links.removeAt(i);
                  if (selected >= links.length) selected = links.isEmpty ? -1 : 0;
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setStringList('uzz_links', links);
                  setState(() {});
                  Navigator.pop(context);
                  Navigator.pop(context);
                  showServers();
                }, child: Text('Hapus', style: TextStyle(color: Colors.red))),
              ],
            ));
          },
          child: Text('Hapus Server', style: TextStyle(color: Colors.red)),
        )),
      ],
    ));
  });
}

  @override
    String _formatSpeed(dynamic v) {
    double b = double.tryParse(v.toString()) ?? 0;
    if (b < 1024) return "${b.toStringAsFixed(0)} B/s";
    if (b < 1024 * 1024) return "${(b / 1024).toStringAsFixed(1)} KB/s";
    return "${(b / 1024 / 1024).toStringAsFixed(2)} MB/s";
    }
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Row(children: [Icon(Icons.shield, color: Color(0xFF4CAF50)), SizedBox(width: 8), Text("UZZ TUNNEL", style: TextStyle(fontWeight: FontWeight.bold))]), actions: [Icon(Icons.settings), SizedBox(width: 16)]),
      body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
        Container(padding: EdgeInsets.all(10), decoration: BoxDecoration( color: Colors.black, borderRadius: BorderRadius.circular(16)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_stat("Ping", pingText), _stat("Download", downText), _stat("Upload", upText)])),
        SizedBox(height: 8),
        const SizedBox(height: 60),
        GestureDetector(onTap: isConnecting ? null : toggleConnect, child: Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: isConnected ? [Colors.green,Colors.green] : [Colors.grey.shade700, Colors.grey.shade900]), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 30)]), child: isConnecting ? CircularProgressIndicator(color: Colors.white) : Icon(Icons.power_settings_new, size: 48, color: Colors.white))),
        SizedBox(height: 6),
        Text(statusText, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isConnected ? Colors.green : isConnecting ? Colors.orange : Colors.red)),
        isConnected
    ? const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, color: Colors.grey, size: 20),
          SizedBox(width: 8),
          Text("Selamat berselancar", style: TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      )
    : const Text("Ketuk tombol untuk menghubungkan", style: TextStyle(color: Colors.grey, fontSize: 14)),
        SizedBox(height: 8),
        Text(currentName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        SizedBox(height: 4),


  Spacer(),      
        Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    SizedBox(
      width: 150,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: () {
           showImport();
        },
        icon: icon: Icon(Icons.download, color: Colors.green, size: 28),
label: Text('Import', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
elevation: 0,
shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
        ),
      ),
    ),
    SizedBox(width: 10),
    SizedBox(
      width: 150,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: () {
          showServers();
        },
        icon: Icon(Icons.storage, color: Colors.green, size: 28),
label: Text('Server', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
elevation: 0,
shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
        ),
      ),
    ),
  ],
),

SizedBox(height: 10),
        
        Text("Versi 1.0.0", style: TextStyle(color: Colors.grey)),
        Text("Powered by Usmuni Alghazali", style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 70),
        ],
        ),
      ));
                    }
  Widget _stat(String l, String v) => Column(children: [Text(v, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text(l, style: TextStyle(color: Colors.grey, fontSize: 12))]);
    void _importConfig() {
  final ctrl = TextEditingController();
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Import Config'),
      content: TextField(
        controller: ctrl,
        maxLines: 5,
        decoration: const InputDecoration(
          hintText: 'Paste link vmess:// / vless:// / trojan:// di sini',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            final link = ctrl.text.trim();
            if (link.isEmpty) return;
            Navigator.pop(context);
            links.add(link);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setStringList('uzz_links', links);
            setState(() {
              selected = links.length - 1;
            });
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Ditambah: ${_getName(link, selected)}')),
            );
          },
          child: const Text('Tambah'),
        ),
      ],
    ),
  );
    }

}
