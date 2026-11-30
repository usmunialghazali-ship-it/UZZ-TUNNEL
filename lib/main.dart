import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';

void main() {
  runApp(MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    scaffoldBackgroundColor: Colors.blue,
    brightness: Brightness.dark,
  ),
  home: HomePage(),
));
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<String> names = [];
  final List<String> links = [];
  final List<String> pings = [];
  int selected = -1;
  bool connected = false;
  bool connecting = false;
  String status = 'Ready';
  Timer? timer;
  late final V2ray v2ray;

  @override
  void initState() {
    super.initState();
    v2ray = V2ray(
      onStatusChanged: (s) {
        if (!mounted) return;
        setState(() {
          connected = s.state.toUpperCase() == 'CONNECTED';
          status = s.state;
        });
      },
    );
    _load();
    _pingAll();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      names.clear();
      links.clear();
      names.addAll(prefs.getStringList('names') ?? []);
      links.addAll(prefs.getStringList('links') ?? []);
      if (names.isEmpty) {
        names.add('Config 1');
        links.add('');
      }
      selected = 0;
      pings.clear();
pings.addAll(List.filled(links.length, '-'));
    });
  }
Future<void> _pingAll() async {
  for (int i = 0; i < links.length; i++) {
    try {
      String link = links[i];
      String host = link.contains('@') ? link.split('@')[1].split(':')[0].split('?')[0].split('/')[0] : '';
      if (host.isEmpty) continue;
      final sw = Stopwatch()..start();
      final socket = await Socket.connect(host, 443, timeout: Duration(seconds: 3));
      socket.destroy();
      sw.stop();
      setState(() {
        while (pings.length <= i) pings.add('-');
        pings[i] = '${sw.elapsedMilliseconds}ms';
      });
    } catch (e) {
      setState(() {
        while (pings.length <= i) pings.add('-');
        pings[i] = 'Timeout';
      });
    }
  }
}
  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('names', names);
    await prefs.setStringList('links', links);
  }

  Future<void> _toggle() async {
    if (selected < 0 || selected >= links.length) return;
    if (links[selected].isEmpty) {
      setState(() => status = 'Isi link config dulu');
      return;
    }
    if (connected || connecting) {
      await v2ray.stopV2Ray();
      if (!mounted) return;
      setState(() {
        connected = false;
        connecting = false;
        status = 'Disconnected';
      });
      return;
    }
    setState(() {
      connecting = true;
      status = 'Connecting...';
    });
    try {
  final rawLink = links[selected].trim();
  if (!rawLink.startsWith('vmess://') &&
      !rawLink.startsWith('vless://') &&
      !rawLink.startsWith('trojan://') &&
      !rawLink.startsWith('ss://')) {
    setState(() {
      connecting = false;
      status = 'Config tidak valid';
    });
    return;
  }
    final granted = await v2ray.requestPermission();
  if (!granted) {
    setState(() {
      connecting = false;
      status = 'Izin VPN ditolak';
    });
    return;
  }
      
      final  parsed = V2ray.parseFromURL(rawLink);
  await v2ray.startV2Ray(
    remark: names[selected],
  config: parsed.getFullConfiguration(),
  proxyOnly: false,
);
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
      });
      if (!mounted) return;
      setState(() {
        connected = true;
        connecting = false;
        status = 'Connected';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        connecting = false;
        status = 'Error: $e';
      });
    }
  }

  Future<void> _addConfig() async {
    final nameC = TextEditingController();
    final linkC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Color(0xFF1E1E1E),
        title: const Text('Tambah Config'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameC, style: TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Nama', labelStyle: TextStyle(color: Colors.white70))),
            TextField(controller: linkC, style: TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Link VLESS / VMESS', labelStyle: TextStyle(color: Colors.white70))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    if (nameC.text.isEmpty || linkC.text.isEmpty) return;
    setState(() {
      names.add(nameC.text);
      links.add(linkC.text);
      selected = names.length - 1;
      status = 'Ready';
    });
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final selectedName = (selected >= 0 && selected < names.length) ? names[selected] : '-';
    return Scaffold(
      backgroundColor: Colors.red,
      appBar: AppBar(
          iconTheme: const IconThemeData(color: Colors.white, size: 28),
  actionsIconTheme: const IconThemeData(color: Colors.white, size: 28),
        title: const Text(
  'UZZ TUNNEL',
  style: TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.bold,
    letterSpacing: 2,
  ),
),
        backgroundColor: const Color(0xFF1F1F1F),
        actions: [
                  IconButton(
          onPressed: _load,
          icon: const Icon(Icons.refresh, color: Colors.white, size: 28),
        ),
        IconButton(
          onPressed: _addConfig,
          icon: const Icon(Icons.add, color: Colors.white, size: 30),
        ),
        ],
      ),
      body: Container(color:Colors.black,width:double.infinity,height:double.infinity,child:Column(
        color: Color(0xFF121212),
        child: Column(
        children: [             
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('STATUS', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        Text(status, style: TextStyle(color: connected ? Color(0xFF00E676) : Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        Text(selectedName ?? 'Pilih server', style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                    InkWell(
                      onTap: _toggle,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(color: connected ? const Color(0xFF4CAF50) : Colors.grey, shape: BoxShape.circle),
                        child: Icon(connected ? Icons.stop : Icons.play_arrow, color: Colors.white, size: 36),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ColoredBox(
  color: Colors.green,
  child: ListView.builder(
              itemBuilder: (ctx, i) {
                final isSel = i == selected;
                return ListTile(
                  leading: Icon(Icons.vpn_lock, color: isSel ? Color(0xFF4CAF50) : Colors.white54),
                  title: Text(names[i], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text('Ping: ${pings[i]}', style: const TextStyle(color: Colors.white54)),
                  trailing: IconButton(
  icon: const Icon(Icons.delete, color: Colors.red),
  onPressed: () {
    setState(() {
      names.removeAt(i);
      links.removeAt(i);
      pings.removeAt(i);
      if (selected == i) {
        selected = -1;
      } else if (selected > i) {
        selected--;
      }
    });
    _save();
  },
),
                  onTap: () {
                    setState(() {
                      selected = i;
                      status = 'Ready';
                    });
                  },
                );
              },
            ),
              ),
          ),
        ],
      ),
             ),         
    );
  }
}
