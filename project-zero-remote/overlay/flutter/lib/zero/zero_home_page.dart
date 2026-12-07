// Project Zero – eigene Startseite (ersetzt die RustDesk-Startseite im Hauptfenster).
//
// Die Verbindung selbst (Protokoll, Bildübertragung, Eingaben) läuft über den
// RustDesk-Kern. Diese Datei enthält nur Oberfläche und ruft die vorhandenen
// Funktionen auf (connect, bind.*). Das Fernsteuerungsfenster ist vorerst noch
// das von RustDesk.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:provider/provider.dart';

import 'zero_theme.dart';

class ZeroHomePage extends StatefulWidget {
  const ZeroHomePage({Key? key}) : super(key: key);

  @override
  State<ZeroHomePage> createState() => _ZeroHomePageState();
}

class _ZeroHomePageState extends State<ZeroHomePage>
    with AutomaticKeepAliveClientMixin {
  final _idController = TextEditingController();
  final _passwordController = TextEditingController();
  Timer? _timer;
  String _status = '';
  bool _connecting = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // Eigene ID und Status regelmäßig aktualisieren.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      await gFFI.serverModel.fetchID();
      final error = await bind.mainGetError();
      if (mounted && error != _status) {
        setState(() => _status = error);
      }
    });
    bind.mainLoadRecentPeers();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _connect([String? id, String? password]) async {
    final target = (id ?? _idController.text).replaceAll(' ', '').trim();
    if (target.isEmpty || _connecting) return;
    setState(() => _connecting = true);
    try {
      final pw = password ?? _passwordController.text;
      await connect(context, target, password: pw.isEmpty ? null : pw);
    } finally {
      // Kurze Sperre gegen Doppelklick.
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: gFFI.serverModel),
        ChangeNotifierProvider.value(value: gFFI.recentPeersModel),
      ],
      child: Scaffold(
        backgroundColor: ZeroColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 24),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 340, child: _ownDeviceCard()),
                      const SizedBox(width: 24),
                      Expanded(child: _connectArea()),
                    ],
                  ),
                ),
                if (_status.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(_status,
                      style: const TextStyle(color: ZeroColors.danger)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset('assets/wucherer-pro-logo.png',
              width: 44, height: 44),
        ),
        const SizedBox(width: 14),
        const Text('Wucherer',
            style: TextStyle(
                color: ZeroColors.text,
                fontSize: 22,
                fontWeight: FontWeight.w700)),
        const Text('.',
            style: TextStyle(
                color: ZeroColors.accent,
                fontSize: 22,
                fontWeight: FontWeight.w700)),
        const Text('Pro',
            style: TextStyle(
                color: ZeroColors.text,
                fontSize: 22,
                fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        const Text('REMOTE',
            style: TextStyle(
                color: ZeroColors.textMuted,
                fontSize: 12,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w600)),
        const Spacer(),
        Consumer<ServerModel>(
          builder: (context, model, _) {
            final ok = model.connectStatus == 1;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: ZeroColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ZeroColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle,
                      size: 10,
                      color: ok ? ZeroColors.accent : ZeroColors.danger),
                  const SizedBox(width: 8),
                  Text(ok ? 'Server verbunden' : 'Server nicht erreichbar',
                      style: const TextStyle(
                          color: ZeroColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // Linke Karte: eigene Geräte-ID und Einmalpasswort.
  Widget _ownDeviceCard() {
    return _card(
      title: 'Dieses Gerät',
      child: Consumer<ServerModel>(
        builder: (context, model, _) {
          final id = model.serverId.text;
          final pw = model.serverPasswd.text;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _copyField('Deine ID', id),
              const SizedBox(height: 16),
              _copyField('Einmalpasswort', pw),
              const SizedBox(height: 16),
              Text(
                'Gib ID und Passwort weiter, damit sich jemand mit diesem '
                'Gerät verbinden kann.',
                style: const TextStyle(
                    color: ZeroColors.textMuted, fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _copyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: ZeroColors.textMuted, fontSize: 12)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                value.isEmpty ? '…' : value,
                style: const TextStyle(
                    color: ZeroColors.text,
                    fontSize: 22,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Kopieren',
              icon: const Icon(Icons.copy_rounded,
                  size: 18, color: ZeroColors.textMuted),
              onPressed: value.isEmpty
                  ? null
                  : () => Clipboard.setData(
                      ClipboardData(text: value.replaceAll(' ', ''))),
            ),
          ],
        ),
      ],
    );
  }

  // Rechte Seite: Verbinden + zuletzt verwendete Geräte.
  Widget _connectArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _card(
          title: 'Mit Gerät verbinden',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: _input(_idController, 'Geräte-ID', onSubmit: _connect),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _input(_passwordController, 'Passwort',
                    obscure: true, onSubmit: _connect),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: ZeroColors.accent,
                      foregroundColor: ZeroColors.onAccent,
                      padding: const EdgeInsets.symmetric(horizontal: 22)),
                  onPressed: _connecting ? null : () => _connect(),
                  child: Text(_connecting ? 'Verbinde …' : 'Verbinden'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: _card(
            title: 'Zuletzt verbunden',
            child: Consumer<Peers>(
              builder: (context, model, _) {
                final peers = model.peers;
                if (peers.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Noch keine Verbindungen.',
                        style: TextStyle(color: ZeroColors.textMuted)),
                  );
                }
                return ListView.separated(
                  itemCount: peers.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: ZeroColors.border),
                  itemBuilder: (context, i) => _peerTile(peers[i]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _peerTile(Peer peer) {
    final subtitle = [peer.hostname, peer.username]
        .where((e) => e.isNotEmpty)
        .join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        peer.online ? Icons.circle : Icons.circle_outlined,
        size: 12,
        color: peer.online ? ZeroColors.accent : ZeroColors.textMuted,
      ),
      title: Text(peer.getId(),
          style: const TextStyle(
              color: ZeroColors.text, fontWeight: FontWeight.w600)),
      subtitle: subtitle.isEmpty
          ? null
          : Text(subtitle,
              style: const TextStyle(color: ZeroColors.textMuted)),
      trailing: TextButton(
        onPressed: () => _connect(peer.id, ''),
        child: const Text('Verbinden'),
      ),
      onTap: () => _connect(peer.id, ''),
    );
  }

  Widget _input(TextEditingController c, String label,
      {bool obscure = false, Future<void> Function([String?, String?])? onSubmit}) {
    return TextField(
      controller: c,
      obscureText: obscure,
      style: const TextStyle(color: ZeroColors.text),
      onSubmitted: (_) => onSubmit?.call(),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: ZeroColors.textMuted),
        filled: true,
        fillColor: ZeroColors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ZeroColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ZeroColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ZeroColors.accent),
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ZeroColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ZeroColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: const TextStyle(
                  color: ZeroColors.accent,
                  fontFamily: 'monospace',
                  fontSize: 12,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Flexible(child: child),
        ],
      ),
    );
  }
}
