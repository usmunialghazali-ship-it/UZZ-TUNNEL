import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';

void main() => runApp(const UzzApp());

class UzzApp extends StatelessWidget {
  const UzzApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const HomePage(),
    );
  }
}

class ConfigItem {
  final String name;
  final String link;
  ConfigItem(this.name, this.link);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final V2ray v2ray;
  String status = 'Ready';
  bool connected = false;
  bool connecting = false;
  int selected = 0;
  int seconds = 0;
  int up = 0;
int down = 0;
  Timer? timer;
  List<ConfigItem> configs = [];

  @override
  void initState() {
    super.initState();
    v2ray = V2ray(
  onStatusChanged: (s) {
  if (!mounted) return;
  setState(() {
    status = s.state;
    connected = s.state == 'Connected';
    if (connected) {
      connecting = false;
      timer?.cancel();
      seconds = 0;
      timer = Timer.periodic(Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() { seconds++; });
      });
    }
    if (s.state == 'Disconnected' || s.state == 'Error') {
      connecting = false;
      connected = false;
      timer?.cancel();
    }
  });
},
);
  }

  String fmt(int s) {
    final h = (s ~/ 3600).toString().padLeft(2, '0');
    final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final d = (s % 60).toString().padLeft(2, '0');
    return '$h:$m:$d';
  }

  Future<void> toggle() async {
    if (configs.isEmpty) {
      setState(() => status = 'Error: Belum ada config');
      return;
    }
    if (connected || connecting) {
      await v2ray.stopV2Ray();
      setState(() {
        status = 'Ready';
        connected = false;
        connecting = false;
      });
      timer?.cancel();
      return;
    }

    setState(() {
      connecting = true;
      status = 'Connecting...';
    });

    try {
      final link = configs[selected].link.trim();
      final parsed = V2ray.parseFromURL(link);
      final fullConfig = parsed.getFullConfiguration();

      await v2ray.initialize();
if (!await v2ray.requestPermission()) {
  setState(() {
    connecting = false;
    status = 'Permission ditolak';
  });
  return;
}
await v2ray.startV2Ray(
  remark: configs[selected].name,
  config: fullConfig,
);

      // Kalo 5 detik ga ada kabar Connected, anggap gagal
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted && connecting && !connected) {
          setState(() {
            status = 'Error: Core tidak merespon, cek config / izin VPN';
            connecting = false;
          });
        }
      });

      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (_) async {
  if (!connected || !mounted) return;
  try {
    final d = await v2ray.getDownloadSpeed();
    final u = await v2ray.getUploadSpeed();
    if (mounted) setState(() { seconds++; down = d; up = u; });
  } catch (_) {
    if (mounted) setState(() => seconds++);
  }
});
    } catch (e) {
      if (!mounted) return;
      setState(() {
        status = 'Error: $e';
        connecting = false;
        connected = false;
      });
    }
  }

  void addConfig() {
    final nameC = TextEditingController();
    final linkC = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Config'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Nama')),
            TextField(controller: linkC, decoration: const InputDecoration(labelText: 'vmess:// / vless:// / trojan://')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          TextButton(
            onPressed: () {
              if (linkC.text.trim().isEmpty) return;
              setState(() {
                configs.add(ConfigItem(nameC.text.trim().isEmpty ? 'Config ${configs.length + 1}' : nameC.text.trim(), linkC.text.trim()));
                selected = configs.length - 1;
                status = 'Ready';
              });
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('UZZ TUNNEL'),
        backgroundColor: const Color(0xFF121212),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => status = 'Ready'))],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        status,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    InkWell(
                      onTap: toggle,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: connected ? Colors.green : Colors.grey.shade800,
                        ),
                        child: Icon(Icons.power_settings_new, size: 36, color: connected ? Colors.white : Colors.grey),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(children: [const Text('UP', style: TextStyle(color: Colors.grey)), Text(connected ? 'Connected' : '0 B/s')]),
                    Column(children: [const Text('DOWN', style: TextStyle(color: Colors.grey)), Text(connected ? 'Connected' : '0 B/s')]),
                    Column(children: [const Text('TIME', style: TextStyle(color: Colors.grey)), Text(fmt(seconds), style: const TextStyle(fontWeight: FontWeight.bold))]),
                  ],
                ),
                if (configs.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(configs[selected].link, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: configs.length,
              itemBuilder: (_, i) => ListTile(
                leading: Icon(Icons.circle, color: i == selected ? Colors.green : Colors.grey, size: 16),
                title: Text(configs[i].name),
                subtitle: Text(configs[i].link, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => setState(() => configs.removeAt(i)),
                ),
                onTap: () => setState(() => selected = i),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: addConfig,
        child: const Icon(Icons.add),
      ),
    );
  }
}
