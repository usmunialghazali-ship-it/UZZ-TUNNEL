import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() { runApp(UzzTunnelApp()); }

class UzzTunnelApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: HomePage());
  }
}

class Config {
  String name, location, protocol, port, network, address, uuid, path, host, raw;
  Config({required this.name, required this.location, required this.protocol, required this.port, required this.network, required this.address, required this.uuid, required this.path, required this.host, required this.raw});
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isConnected = false;
  List<Config> configs = [
    Config(name: "Alvaro", location: "Singapore", protocol: "VLESS", port: "443", network: "WS", address: "sg.example.com", uuid: "-", path: "/", host: "sg.example.com", raw: ""),
  ];
  int selected = 0;
  TextEditingController importCtrl = TextEditingController();

  Config get current => configs[selected];

  void toggleConnect() { setState(() { isConnected = !isConnected; }); }

  // PARSE VLESS://
  void parseAndAdd(String link) {
    link = link.trim();
    try {
      if (!link.startsWith("vless://") && !link.startsWith("vmess://") && !link.startsWith("trojan://")) {
        throw "Bukan link vless/vmess/trojan";
      }
      Uri uri = Uri.parse(link);
      String name = Uri.decodeComponent(uri.fragment.isNotEmpty ? uri.fragment : "Config Baru");
      String proto = link.startsWith("vless") ? "VLESS" : link.startsWith("vmess") ? "VMESS" : "TROJAN";
      String port = uri.hasPort ? uri.port.toString() : "443";
      String net = uri.queryParameters['type'] ?? uri.queryParameters['net'] ?? "WS";
      String path = uri.queryParameters['path'] ?? "/";
      String host = uri.queryParameters['host'] ?? uri.queryParameters['sni'] ?? uri.host;

      // Tebak lokasi dari nama / host
      String loc = "Singapore";
      String low = (name + host).toLowerCase();
      if (low.contains("japan") || low.contains("jp") || low.contains("tokyo")) loc = "Japan";
      else if (low.contains("us") || low.contains("amerika") || low.contains("usa")) loc = "USA";
      else if (low.contains("id") || low.contains("indo") || low.contains("jakarta")) loc = "Indonesia";
      else if (low.contains("sg") || low.contains("singapore")) loc = "Singapore";

      setState(() {
        configs.add(Config(name: name, location: loc, protocol: proto, port: port, network: net.toUpperCase(), address: uri.host, uuid: uri.userInfo.split('@').first, path: path, host: host, raw: link));
        selected = configs.length - 1;
        isConnected = false;
      });
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Config $name ditambahkan!")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal import: $e")));
    }
  }

  void showImport() {
    showDialog(context: context, builder: (c) => AlertDialog(
      title: Text("Import Config"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: importCtrl, maxLines: 4, decoration: InputDecoration(hintText: "Tempel link vless://... di sini", border: OutlineInputBorder())),
        SizedBox(height: 10),
        ElevatedButton.icon(onPressed: () async { var data = await Clipboard.getData('text/plain'); if (data?.text != null) importCtrl.text = data!.text!; }, icon: Icon(Icons.paste), label: Text("Tempel dari Clipboard")),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text("Batal")),
        ElevatedButton(onPressed: () => parseAndAdd(importCtrl.text), child: Text("Import")),
      ],
    ));
  }

  void showServers() {
    showModalBottomSheet(context: context, builder: (c) => Container(padding: EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text("Pilih Server", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      SizedBox(height: 10),
      ...List.generate(configs.length, (i) => ListTile(
        leading: Icon(Icons.public, color: Colors.blue),
        title: Text(configs[i].name),
        subtitle: Text("${configs[i].location} - ${configs[i].protocol} : ${configs[i].port}"),
        trailing: i == selected ? Icon(Icons.check, color: Colors.green) : null,
        onTap: () { setState(() { selected = i; isConnected = false; }); Navigator.pop(context); },
      )),
    ])));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0A0E2A),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Row(children: [Icon(Icons.shield, color: Colors.blue), SizedBox(width: 8), Text("UZZ TUNNEL", style: TextStyle(fontWeight: FontWeight.bold))]), actions: [Icon(Icons.settings), SizedBox(width: 16)]),
      body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
        Container(padding: EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(16)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_stat("Ping", isConnected ? "24 ms" : "0 ms"), _stat("Download", isConnected ? "12.5 MB/s" : "0 B/s"), _stat("Upload", isConnected ? "8.2 MB/s" : "0 B/s")])),
        SizedBox(height: 30),
        GestureDetector(onTap: toggleConnect, child: Container(width: 180, height: 180, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: isConnected ? [Colors.blue, Colors.purple] : [Colors.grey.shade700, Colors.grey.shade900]), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 30)]), child: Icon(Icons.power_settings_new, size: 80, color: Colors.white))),
        SizedBox(height: 16),
        Text(isConnected ? "VPN Terhubung" : "VPN Terputus", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isConnected ? Colors.green : Colors.red)),
        Text(isConnected ? "Terhubung ke ${current.location}" : "Ketuk tombol untuk menghubungkan", style: TextStyle(color: Colors.grey)),
        SizedBox(height: 30),
        Container(padding: EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(current.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), Container(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(20)), child: Text("AKTIF", style: TextStyle(fontSize: 12)))]),
          SizedBox(height: 8),
          Text("Lokasi: ${current.location}"),
          Text("Protokol: ${current.protocol}  |  Port: ${current.port}  |  Network: ${current.network}"),
          Text("Host: ${current.address}", style: TextStyle(color: Colors.grey, fontSize: 12)),
        ])),
        Spacer(),
        Row(children: [
          Expanded(child: ElevatedButton.icon(onPressed: showImport, icon: Icon(Icons.file_download), label: Text("Import"))),
          SizedBox(width: 12),
          Expanded(child: ElevatedButton.icon(onPressed: showServers, icon: Icon(Icons.list), label: Text("Server (${configs.length})"))),
        ]),
        SizedBox(height: 10),
        Text("Versi 1.0.0", style: TextStyle(color: Colors.grey)),
      ])),
    );
  }

  Widget _stat(String label, String value) => Column(children: [Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text(label, style: TextStyle(color: Colors.grey, fontSize: 12))]);
}
