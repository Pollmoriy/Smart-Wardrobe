import 'package:flutter/material.dart';
import 'package:mm/core/security/biometric_service.dart';

class BiometricToggleTile extends StatefulWidget {
  const BiometricToggleTile({super.key});

  @override
  State<BiometricToggleTile> createState() => _BiometricToggleTileState();
}

class _BiometricToggleTileState extends State<BiometricToggleTile> {
  final _service = BiometricService.instance;
  bool _loaded = false;
  bool _available = false;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final available = await _service.isAvailable;
    if (!mounted) return;
    setState(() {
      _available = available;
      _enabled = _service.isEnabled;
      _loaded = true;
    });
  }

  Future<void> _toggle(bool value) async {
    if (value) {
      final ok = await _service.enable();
      if (!mounted) return;
      setState(() => _enabled = ok);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not enable biometric unlock.')),
        );
      }
    } else {
      await _service.disable();
      if (!mounted) return;
      setState(() => _enabled = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return SwitchListTile(
      secondary: const Icon(Icons.fingerprint_rounded),
      title: const Text('Biometric unlock'),
      subtitle: Text(
        _available
            ? 'Ask for fingerprint or face when opening the app'
            : 'Set up a fingerprint or face on your device first',
      ),
      value: _enabled,
      onChanged: _available ? _toggle : null,
    );
  }
}