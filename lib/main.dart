import 'package:flutter/material.dart';

void main() {
  runApp(UzzTunnelApp());
}

class UzzTunnelApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isConnected = false;
  String configName = "Alvaro";
  String location = "Singapore";
  String protocol = "VLESS";
  String port = "443";
  String network = "WS";

  void toggleConnect() {
    setState(() {
      isConnected = !isConnected;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0A0E2A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.shield, color: Colors.blue),
            SizedBox(width: 8),
            Text("UZZ TUNNEL", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Icon(Icons.settings),
          SizedBox(width: 16),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stat("Ping", isConnected ? "24 ms" : "0 ms"),
                  _stat("Download", isConnected ? "12.5 MB/s" : "0 B/s"),
                  _stat("Upload", isConnected ? "8.2 MB/s" : "0 B/s"),
                ],
              ),
            ),
            SizedBox(height: 30),
            GestureDetector(
              onTap: toggleConnect,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: isConnected
                        ? [Colors.blue, Colors.purple]
                        : [Colors.grey.shade700, Colors.grey.shade900],
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 30)
                  ],
                ),
                child: Icon(Icons.power_settings_new, size: 80, color: Colors.white),
              ),
            ),
            SizedBox(height: 16),
            Text(
              isConnected ? "VPN Terhubung" : "VPN Terputus",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isConnected ? Colors.green : Colors.red),
            ),
            Text(isConnected ? "Terhubung ke $location" : "Ketuk tombol untuk menghubungkan",
                style: TextStyle(color: Colors.grey)),
            SizedBox(height: 30),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(configName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(20)),
                        child: Text("AKTIF", style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text("Lokasi: $location"),
                  Text("Protokol: $protocol  |  Port: $port  |  Network: $network"),
                ],
              ),
            ),
            Spacer(),
            Row(
              children: [
                Expanded(child: ElevatedButton.icon(onPressed: () {}, icon: Icon(Icons.file_download), label: Text("Import"))),
                SizedBox(width: 12),
                Expanded(child: ElevatedButton.icon(onPressed: () {}, icon: Icon(Icons.list), label: Text("Server"))),
              ],
            ),
            SizedBox(height: 10),
            Text("Versi 1.0.0", style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}
