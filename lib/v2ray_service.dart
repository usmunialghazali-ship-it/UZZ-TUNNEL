import 'dart:convert';
import 'package:flutter/services.dart';

class V2RayService {
  static const _channel = MethodChannel('uzz_tunnel/v2ray');

  // START / STOP - manggil Kotlin (mesin PattNG)
  static Future<void> connect(String configJson) async {
    await _channel.invokeMethod('start', {'config': configJson});
  }
  static Future<void> disconnect() async {
    await _channel.invokeMethod('stop');
  }
  static Future<String> getCoreVersion() async {
    return await _channel.invokeMethod('getCoreVersion');
  }

  // PARSER - dari PattNG, di-port ke Dart
  // Input: vless://uuid@host:port?security=reality...
  // Output: Map buat dibikin JSON Xray
  static Map<String, dynamic> parseLink(String link) {
    final uri = Uri.parse(link);
    return {
      'protocol': uri.scheme, // vless / vmess / trojan
      'id': uri.userInfo.isEmpty ? '' : uri.userInfo.split(':').first,
      'address': uri.host,
      'port': uri.port,
      'params': uri.queryParameters,
      'remark': uri.fragment.isEmpty ? 'UZZ Server' : Uri.decodeComponent(uri.fragment),
    };
  }

  // CONFIG BUILDER - JSON buat Xray-core
  // Ini inti dari PattNG, yang bikin VLESS / Trojan jalan
  static String buildConfig(Map<String, dynamic> s) {
    final protocol = s['protocol'] as String;
    final params = s['params'] as Map<String, String>;

    Map<String, dynamic> outboundSettings = {};
    if (protocol == 'vless') {
      outboundSettings = {
        'vnext': [
          {
            'address': s['address'],
            'port': s['port'],
            'users': [
              {
                'id': s['id'],
                'flow': params['flow'] ?? '',
                'encryption': params['encryption'] ?? 'none',
              }
            ]
          }
        ]
      };
    } else if (protocol == 'trojan') {
      outboundSettings = {
        'servers': [
          {'address': s['address'], 'port': s['port'], 'password': s['id']}
        ]
      };
    } else if (protocol == 'vmess') {
      // VMess biasanya base64 JSON, handle di parseLink kalau perlu
      outboundSettings = {
        'vnext': [
          {
            'address': s['address'],
            'port': s['port'],
            'users': [
              {'id': s['id'], 'alterId': 0, 'security': 'auto'}
            ]
          }
        ]
      };
    }

    final config = {
      'log': {'loglevel': 'warning'},
      'inbounds': [
        {
          'port': 10808,
          'protocol': 'socks',
          'sniffing': {'enabled': true, 'destOverride': ['http', 'tls']},
          'settings': {'auth': 'noauth', 'udp': true}
        }
      ],
      'outbounds': [
        {
          'protocol': protocol,
          'settings': outboundSettings,
          'streamSettings': {
            'network': params['type'] ?? 'tcp',
            'security': params['security'] ?? 'none',
            'realitySettings': params['security'] == 'reality'
                ? {
                    'serverName': params['sni'] ?? '',
                    'fingerprint': params['fp'] ?? 'chrome',
                    'publicKey': params['pbk'] ?? '',
                    'shortId': params['sid'] ?? '',
                  }
                : null,
            'wsSettings': params['type'] == 'ws'
                ? {'path': params['path'] ?? '/', 'headers': {'Host': params['host'] ?? ''}}
                : null,
          },
          'tag': 'proxy'
        },
        {'protocol': 'freedom', 'tag': 'direct'},
        {'protocol': 'blackhole', 'tag': 'block'}
      ],
      'routing': {
        'domainStrategy': 'IPIfNonMatch',
        'rules': [
          {'type': 'field', 'ip': ['geoip:private'], 'outboundTag': 'direct'},
          {'type': 'field', 'domain': ['geosite:private'], 'outboundTag': 'direct'}
        ]
      }
    };
    return jsonEncode(config);
  }

  // Helper: link -> langsung jadi JSON siap kirim ke core
  static String linkToConfig(String link) {
    return buildConfig(parseLink(link));
  }
}
// Alias biar main.dart lama tetep jalan
class V2RayURL {
  static Map<String, dynamic> parseFromURL(String url) {
    return V2RayService.parseLink(url);
  }
}
