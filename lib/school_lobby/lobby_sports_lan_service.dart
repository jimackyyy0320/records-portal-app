import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../services/device_bridge_service.dart';

/// Connection transport chosen by the student when hosting or joining a Sports Complex match.
enum SportsConnectionMode {
  localWifiLan,
  onlineCloud;

  String get shortLabel =>
      this == SportsConnectionMode.localWifiLan ? 'Wi-Fi / Hotspot LAN' : 'Online Multiplayer';

  String get emoji => this == SportsConnectionMode.localWifiLan ? '📶' : '🌐';
}

/// Discovered nearby LAN host broadcasting on the same Wi-Fi or Mobile Hotspot.
class LanSportsHostBeacon {
  final String matchId;
  final String modeName;
  final String hostUserId;
  final String hostNickname;
  final String hostIp;
  final int hostPort;
  final int humanCount;
  final int maxPlayers;
  final int lastSeenMs;

  const LanSportsHostBeacon({
    required this.matchId,
    required this.modeName,
    required this.hostUserId,
    required this.hostNickname,
    required this.hostIp,
    required this.hostPort,
    required this.humanCount,
    required this.maxPlayers,
    required this.lastSeenMs,
  });

  bool isExpired(int nowMs) => nowMs - lastSeenMs > 5500;
}

class _LanPeerEndpoint {
  final InternetAddress address;
  final int port;
  int lastSeenMs;

  _LanPeerEndpoint({
    required this.address,
    required this.port,
    required this.lastSeenMs,
  });

  String get key => '${address.address}:$port';
}

/// ═══════════════════════════════════════════════════════════════════════════
///  ZERO-LAG LOCAL WI-FI / HOTSPOT LAN TRANSPORT FOR SPORTS COMPLEX
/// ═══════════════════════════════════════════════════════════════════════════
/// Connects students directly over their local Wi-Fi or Mobile Hotspot using
/// lightweight `dart:io` UDP sockets (discovery beacon on port `45821`, direct
/// 30 Hz gameplay sync on port `45822`) with `< 5ms` LAN latency and manual
/// Host IP fallback when school routers block UDP broadcast!
class LobbySportsLanService extends ChangeNotifier {
  LobbySportsLanService._();
  static final LobbySportsLanService instance = LobbySportsLanService._();

  static const int kDiscoveryPort = 45821;
  static const int kDefaultGamePort = 45822;
  static const int kKeepaliveIntervalMs = 3500;
  static const int kPeerTimeoutMs = 15000;

  RawDatagramSocket? _discoverySocket;
  StreamSubscription<RawSocketEvent>? _discoverySub;
  RawDatagramSocket? _gameSocket;
  StreamSubscription<RawSocketEvent>? _gameSub;
  Timer? _beaconTimer;
  Timer? _keepaliveTimer;
  bool _multicastLockHeld = false;

  bool _isHostingLan = false;
  bool _isConnectedClient = false;
  String _localIpAddress = '';
  int _boundGamePort = kDefaultGamePort;
  String? _statusError;

  // Connected peer endpoints (host tracks all LAN clients; client tracks host endpoint)
  final Map<String, _LanPeerEndpoint> _clients = <String, _LanPeerEndpoint>{};
  _LanPeerEndpoint? _hostEndpoint;

  // Nearby LAN hosts discovered on the same Wi-Fi / Hotspot
  final Map<String, LanSportsHostBeacon> _discoveredHosts =
      <String, LanSportsHostBeacon>{};

  // Current host beacon metadata provider
  Map<String, dynamic> Function()? _hostBeaconBuilder;

  /// Callback delivering received LAN gameplay JSON packets to `LobbySportsMatchService`.
  void Function(Map<String, dynamic> packet)? onLanPacketReceived;

  /// Callback invoked on the LAN host when a connected client times out (instead of silently dropping).
  void Function(String peerKey)? onPeerDisconnected;

  /// Callback invoked on a LAN client when the host stops responding past [kPeerTimeoutMs].
  void Function(String reason)? onHostConnectionLost;

  bool get isHostingLan => _isHostingLan;
  bool get isConnectedClient => _isConnectedClient;
  bool get isLanActive => _isHostingLan || _isConnectedClient;
  bool get isDiscoveryListening => _discoverySocket != null;
  int get connectedClientCount => _clients.length;
  String get localIpAddress => _localIpAddress;
  int get boundGamePort => _boundGamePort;
  String? get statusError => _statusError;

  Future<void> _syncMulticastLock() async {
    final shouldHold = _discoverySocket != null || _isHostingLan;
    if (shouldHold == _multicastLockHeld) return;
    _multicastLockHeld = shouldHold;
    await DeviceBridgeService.instance.setWifiMulticastLock(shouldHold);
  }

  List<LanSportsHostBeacon> get discoveredHosts {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _discoveredHosts.values
        .where((b) => !b.isExpired(now))
        .toList()
      ..sort((a, b) => b.lastSeenMs.compareTo(a.lastSeenMs));
  }

  /// Resolves the device's local Wi-Fi or Mobile Hotspot IPv4 address for display to classmates.
  Future<String> refreshLocalIpAddress() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      String? bestIp;
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('127.') || ip.startsWith('169.254.')) continue;
          // Prioritize Android Hotspot (`192.168.43.*`), iOS Hotspot (`172.20.10.*`), or Wi-Fi (`wlan`/`en`/`192.168.`)
          if (ip.startsWith('192.168.43.') ||
              ip.startsWith('172.20.10.') ||
              name.contains('wlan') ||
              name.contains('ap') ||
              name.contains('wi-fi')) {
            bestIp = ip;
            break;
          }
          bestIp ??= ip;
        }
        if (bestIp != null &&
            (bestIp.startsWith('192.168.43.') ||
                bestIp.startsWith('172.20.10.'))) {
          break;
        }
      }
      _localIpAddress = bestIp ?? '127.0.0.1';
    } catch (_) {
      _localIpAddress = '';
    }
    notifyListeners();
    return _localIpAddress;
  }

  /// Starts passive LAN discovery listening on the student's Wi-Fi / Mobile Hotspot
  /// so nearby hosted courts appear automatically!
  Future<void> startDiscoveryListener() async {
    unawaited(refreshLocalIpAddress());
    if (_discoverySocket != null) return;
    try {
      final sock = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        kDiscoveryPort,
        reuseAddress: true,
      );
      sock.broadcastEnabled = true;
      _discoverySocket = sock;
      _statusError = null;
      unawaited(_syncMulticastLock());
      _discoverySub?.cancel();
      _discoverySub = sock.listen(
        (event) {
          if (event != RawSocketEvent.read) return;
          final dg = sock.receive();
          if (dg == null) return;
          _handleDiscoveryDatagram(dg);
        },
        onError: (Object err) {
          _statusError =
              'LAN discovery socket interrupted ($err) — use Host IP directly.';
          stopDiscoveryListener();
          notifyListeners();
        },
        onDone: () {
          _discoverySub = null;
          _discoverySocket = null;
          unawaited(_syncMulticastLock());
        },
        cancelOnError: true,
      );
    } catch (e) {
      _statusError =
          'LAN broadcast discovery unavailable on this network — use Host IP directly.';
    }
    notifyListeners();
  }

  /// Starts a Direct Local Host on the student's Wi-Fi / Hotspot (zero cloud lag!).
  Future<bool> startLanHost({
    required Map<String, dynamic> Function() beaconBuilder,
  }) async {
    await stopLanSession();
    _hostBeaconBuilder = beaconBuilder;
    await refreshLocalIpAddress();

    try {
      RawDatagramSocket sock;
      try {
        sock = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          kDefaultGamePort,
          reuseAddress: true,
        );
      } catch (_) {
        sock = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
      }
      sock.broadcastEnabled = true;
      _gameSocket = sock;
      _boundGamePort = sock.port;
      _isHostingLan = true;
      _isConnectedClient = false;
      _statusError = null;
      unawaited(_syncMulticastLock());

      _gameSub?.cancel();
      _gameSub = sock.listen(
        (event) {
          if (event != RawSocketEvent.read) return;
          final dg = sock.receive();
          if (dg == null) return;
          _handleGameDatagram(dg, isHostSide: true);
        },
        onError: (Object err) {
          _statusError = 'Local Wi-Fi host socket error: $err';
          unawaited(stopLanSession());
        },
        onDone: () {
          _gameSub = null;
          _gameSocket = null;
        },
        cancelOnError: true,
      );

      // Broadcast LAN discovery beacon every 1.0s so classmates on the same Wi-Fi/Hotspot see the court instantly!
      _beaconTimer?.cancel();
      _sendLanBeaconNow();
      _beaconTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _sendLanBeaconNow(),
      );
      _startKeepaliveWatchdog();
      notifyListeners();
      return true;
    } catch (e) {
      _statusError = 'Could not open local Wi-Fi host socket: $e';
      _isHostingLan = false;
      unawaited(_syncMulticastLock());
      notifyListeners();
      return false;
    }
  }

  /// Connects directly as a LAN client to a classmate's Wi-Fi / Hotspot Host IP & Port!
  Future<bool> connectToLanHost({
    required String hostIp,
    int hostPort = kDefaultGamePort,
    required Map<String, dynamic> joinHandshakePacket,
  }) async {
    await stopLanSession();
    final cleanIp = hostIp.trim();
    final parsedAddr = InternetAddress.tryParse(cleanIp);
    if (parsedAddr == null) {
      _statusError = 'Enter a valid local Wi-Fi IP address (e.g. 192.168.43.1).';
      notifyListeners();
      return false;
    }

    try {
      final sock = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
      );
      _gameSocket = sock;
      _boundGamePort = sock.port;
      _hostEndpoint = _LanPeerEndpoint(
        address: parsedAddr,
        port: hostPort,
        lastSeenMs: DateTime.now().millisecondsSinceEpoch,
      );
      _isHostingLan = false;
      _isConnectedClient = true;
      _statusError = null;

      _gameSub?.cancel();
      _gameSub = sock.listen(
        (event) {
          if (event != RawSocketEvent.read) return;
          final dg = sock.receive();
          if (dg == null) return;
          _handleGameDatagram(dg, isHostSide: false);
        },
        onError: (Object err) {
          _statusError = 'LAN connection lost: $err';
          onHostConnectionLost?.call(_statusError!);
          unawaited(stopLanSession());
        },
        onDone: () {
          _gameSub = null;
          _gameSocket = null;
        },
        cancelOnError: true,
      );

      // Send immediate join handshake twice (UDP reliability burst)
      sendLanPacket(joinHandshakePacket);
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (_isConnectedClient) sendLanPacket(joinHandshakePacket);
      });

      _startKeepaliveWatchdog();
      notifyListeners();
      return true;
    } catch (e) {
      _statusError = 'Could not connect to $cleanIp:$hostPort — check Wi-Fi/Hotspot.';
      _isConnectedClient = false;
      notifyListeners();
      return false;
    }
  }

  void _startKeepaliveWatchdog() {
    _keepaliveTimer?.cancel();
    _keepaliveTimer = Timer.periodic(
      const Duration(milliseconds: kKeepaliveIntervalMs),
      (_) => _onKeepaliveTick(),
    );
  }

  void _onKeepaliveTick() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_isConnectedClient && _hostEndpoint != null) {
      if (now - _hostEndpoint!.lastSeenMs > kPeerTimeoutMs) {
        _statusError =
            'LAN host stopped responding — check that both phones stay on the same Wi-Fi/Hotspot.';
        onHostConnectionLost?.call(_statusError!);
        unawaited(stopLanSession());
        return;
      }
      sendLanPacket(<String, dynamic>{
        'type': 'lan_keepalive',
        'ts': now,
      });
    } else if (_isHostingLan) {
      pruneStalePeers(nowMs: now);
    }
  }

  /// Removes timed-out LAN clients past [kPeerTimeoutMs] and notifies [onPeerDisconnected]
  /// instead of silently dropping idle peers.
  List<String> pruneStalePeers({int? nowMs}) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final dropped = <String>[];
    _clients.removeWhere((key, client) {
      final stale = now - client.lastSeenMs > kPeerTimeoutMs;
      if (stale) dropped.add(key);
      return stale;
    });
    for (final key in dropped) {
      onPeerDisconnected?.call(key);
    }
    if (dropped.isNotEmpty) {
      notifyListeners();
    }
    return dropped;
  }

  /// Sends a compact sports JSON packet directly over the Local Wi-Fi / Hotspot socket!
  void sendLanPacket(Map<String, dynamic> packet) {
    final sock = _gameSocket;
    if (sock == null) return;
    try {
      final bytes = utf8.encode(jsonEncode(packet));
      if (_isHostingLan) {
        pruneStalePeers();
        for (final client in _clients.values) {
          sock.send(bytes, client.address, client.port);
        }
      } else if (_isConnectedClient && _hostEndpoint != null) {
        sock.send(bytes, _hostEndpoint!.address, _hostEndpoint!.port);
      }
    } catch (_) {}
  }

  void _sendLanBeaconNow() {
    final sock = _gameSocket;
    final builder = _hostBeaconBuilder;
    if (!_isHostingLan || sock == null || builder == null) return;
    try {
      final payload = <String, dynamic>{
        'type': 'lan_sports_beacon',
        ...builder(),
        'hostIp': _localIpAddress.isNotEmpty ? _localIpAddress : '127.0.0.1',
        'hostPort': _boundGamePort,
        'ts': DateTime.now().millisecondsSinceEpoch,
      };
      final bytes = utf8.encode(jsonEncode(payload));
      sock.send(bytes, InternetAddress('255.255.255.255'), kDiscoveryPort);
      // Also send directed subnet broadcast (e.g. 192.168.43.255) for Android Hotspots!
      final parts = _localIpAddress.split('.');
      if (parts.length == 4) {
        final subnetBcast =
            InternetAddress.tryParse('${parts[0]}.${parts[1]}.${parts[2]}.255');
        if (subnetBcast != null) {
          sock.send(bytes, subnetBcast, kDiscoveryPort);
        }
      }
    } catch (_) {}
  }

  void _handleDiscoveryDatagram(Datagram dg) {
    try {
      final decoded = jsonDecode(utf8.decode(dg.data));
      if (decoded is! Map) return;
      if (decoded['type'] != 'lan_sports_beacon') return;
      final matchId = decoded['matchId']?.toString() ?? '';
      if (matchId.isEmpty) return;
      final beacon = LanSportsHostBeacon(
        matchId: matchId,
        modeName: decoded['mode']?.toString() ?? 'badminton1v1',
        hostUserId: decoded['hostId']?.toString() ?? '',
        hostNickname: decoded['hostName']?.toString() ?? 'Host',
        hostIp: dg.address.address,
        hostPort: (decoded['hostPort'] as num?)?.toInt() ?? kDefaultGamePort,
        humanCount: (decoded['humans'] as num?)?.toInt() ?? 1,
        maxPlayers: (decoded['maxPlayers'] as num?)?.toInt() ?? 2,
        lastSeenMs: DateTime.now().millisecondsSinceEpoch,
      );
      _discoveredHosts[matchId] = beacon;
      notifyListeners();
    } catch (_) {}
  }

  void _handleGameDatagram(Datagram dg, {required bool isHostSide}) {
    try {
      final decoded = jsonDecode(utf8.decode(dg.data));
      if (decoded is! Map) return;
      final payload = Map<String, dynamic>.from(decoded);
      final now = DateTime.now().millisecondsSinceEpoch;
      final pktType = payload['type']?.toString() ?? '';
      if (isHostSide) {
        final key = '${dg.address.address}:${dg.port}';
        _clients[key] = _LanPeerEndpoint(
          address: dg.address,
          port: dg.port,
          lastSeenMs: now,
        );
        if (pktType == 'lan_keepalive') {
          final ack = utf8.encode(
            jsonEncode(<String, dynamic>{'type': 'lan_keepalive_ack', 'ts': now}),
          );
          _gameSocket?.send(ack, dg.address, dg.port);
          return;
        }
      } else if (_hostEndpoint != null) {
        _hostEndpoint!.lastSeenMs = now;
        if (pktType == 'lan_keepalive_ack') {
          return;
        }
      }
      onLanPacketReceived?.call(payload);
    } catch (_) {}
  }

  /// Stops active LAN hosting / client session while keeping passive discovery clean.
  Future<void> stopLanSession() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _keepaliveTimer?.cancel();
    _keepaliveTimer = null;
    _hostBeaconBuilder = null;
    _clients.clear();
    _hostEndpoint = null;
    _isHostingLan = false;
    _isConnectedClient = false;
    final sub = _gameSub;
    _gameSub = null;
    try {
      await sub?.cancel();
    } catch (_) {}
    try {
      _gameSocket?.close();
    } catch (_) {}
    _gameSocket = null;
    unawaited(_syncMulticastLock());
    notifyListeners();
  }

  void stopDiscoveryListener() {
    final sub = _discoverySub;
    _discoverySub = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    try {
      _discoverySocket?.close();
    } catch (_) {}
    _discoverySocket = null;
    unawaited(_syncMulticastLock());
  }

  /// Test helper for simulating connected LAN clients and verifying keepalive/timeout callbacks.
  @visibleForTesting
  void injectTestClientPeer({
    required String ip,
    required int port,
    required int lastSeenMs,
  }) {
    final addr = InternetAddress.tryParse(ip) ?? InternetAddress.loopbackIPv4;
    final ep = _LanPeerEndpoint(
      address: addr,
      port: port,
      lastSeenMs: lastSeenMs,
    );
    _clients[ep.key] = ep;
  }

  /// Test helper for verifying LAN host discovery UI without binding real OS sockets.
  void injectTestBeacon(LanSportsHostBeacon beacon) {
    _discoveredHosts[beacon.matchId] = beacon;
    notifyListeners();
  }

  void resetForTesting() {
    stopDiscoveryListener();
    unawaited(stopLanSession());
    _discoveredHosts.clear();
    _statusError = null;
    onPeerDisconnected = null;
    onHostConnectionLost = null;
    notifyListeners();
  }
}
