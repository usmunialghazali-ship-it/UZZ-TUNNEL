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
    try {
      var p = V2ray.parseFromURL(currentLink);
      return p.remark.isNotEmpty ? p.remark : "Config ${selected+1}";
    } catch (_) {
      // VMESS base64 manual
      if (currentLink.startsWith("vmess://")) {
        try {
          var j = jsonDecode(utf8.decode(base64Decode(currentLink.replaceAll("vmess://", ""))));
          return j['ps'] ?? "VMESS";
        } catch (_) {}
      }
      return "Config ${selected+1}";
    }
  }
  String get currentInfo {
    if (currentLink.isEmpty) return "Import config dulu";
    try {
      var p = V2ray.parseFromURL(currentLink);
      return "${p.remark} • ${p.getFullConfiguration().length} byte config";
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
          downText = status.download.toString();
upText = status.upload.toString();
        } else if (isConnecting) {
          statusText = "Menghubungkan...";
        } else {
          statusText = "VPN Terputus";
          downText = "0 B/s"; upText = "0 B/s";
        }
      });
    });
    _init();
  }

  Future<void> _init() async {
    await v2ray.initialize(
      notificationIconResourceType: "mipmap",
      notificationIconResourceName: "ic_launcher",
    );
    final prefs = await SharedPreferences.getInstance();
    setState(() { links = prefs.getStringList("uzz_links") ?? []; });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("uzz_links", links);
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
  jsonConfig['routing'] = {"domainStrategy": "IPIfNonMatch", "rules": [{"type": "field", "domain": ["domain:shopee.co.id", "domain:shopee.com", "domain:susercontent.com", "domain:cf.shopee.co.id", "domain:down-id.img.susercontent.com"], "outboundTag": "direct"}, {"type": "field", "ip": ["geoip:private"], "outboundTag": "direct"}]};
  newConfig = jsonEncode(jsonConfig);
}
    bool perm = await v2ray.requestPermission();
    if (!perm) { setState(() { isConnecting = false; statusText = "Izin VPN ditolak"; }); return; }
    await v2ray.startV2Ray(
      remark: parser.remark,
      config: newConfig,
      proxyOnly: false,
      bypassSubnets: ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"],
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
    showModalBottomSheet(context: context, builder: (c) => Container(padding: EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text("Pilih Server ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      ...List.generate(links.length, (i) {
        String name = "Config ${i+1}";
        try { name = V2ray.parseFromURL(links[i]).remark; } catch (_) {
          if (links[i].startsWith("vmess://")) { try { var j = jsonDecode(utf8.decode(base64Decode(links[i].replaceAll("vmess://", "")))); name = j['ps'] ?? name; } catch (_) {} }
        }
        return ListTile(leading: Icon(Icons.public, color: Colors.blue), title: Text(name), subtitle: Text(links[i].substring(0, links[i].length > 30 ? 30 : links[i].length)),trailing: Row(mainAxisSize: MainAxisSize.min, children: [
  if (selected == i) Icon(Icons.check, color: Colors.green),
  IconButton(icon: Icon(Icons.delete, color: Colors.red), onPressed: () async {
    links.removeAt(i);
    if (selected >= links.length) selected = links.isEmpty ? -1 : 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('servers', links);
    setState(() {});
    Navigator.pop(c);
    showServers();
  }),
]), onTap: () async { if (isConnected) await v2ray.stopV2Ray(); setState(() { selected = i; isConnected = false; statusText = "VPN Terputus"; }); Navigator.pop(context); });
      }),
      if (links.isEmpty) Text("Belum ada config, import dulu"),
    ])));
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
        GestureDetector(onTap: isConnecting ? null : toggleConnect, child: Container(width: 85, height: 85, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: isConnected ? [Colors.green,Colors.green] : [Colors.grey.shade700, Colors.grey.shade900]), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 30)]), child: isConnecting ? CircularProgressIndicator(color: Colors.white) : Icon(Icons.power_settings_new, size: 60, color: Colors.white))),
        SizedBox(height: 6),
        Text(statusText, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isConnected ? Colors.green : isConnecting ? Colors.orange : Colors.red)),
        Text(isConnected ? "Terhubung ke $currentName" : "Ketuk tombol untuk menghubungkan", style: TextStyle(color: Colors.grey)),
        SizedBox(height: 8),
        Text(currentName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        SizedBox(height: 4),


  Spacer(),      
        Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    SizedBox(
      width: 140,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: () {
           showImport();
        },
        icon: Icon(Icons.download, color: Colors.white),
        label: Text('Import'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
      ),
    ),
    SizedBox(width: 10),
    SizedBox(
      width: 140,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: () {
          showServers();
        },
        icon: Icon(Icons.storage, color: Colors.white),
        label: Text('Server'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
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
    void importConfig() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur Import belum aktif')),
    );
  }

                       }
