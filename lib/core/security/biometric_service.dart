import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BiometricService extends ChangeNotifier {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  static const _prefix = 'biometric_lock_';

  final _auth = LocalAuthentication();
  SharedPreferences? _prefs;
  bool _locked = false;
  bool _busy = false; // a system biometric prompt is on screen

  bool get locked => _locked;
  bool get busy => _busy;

  String? get _uid => Supabase.instance.client.auth.currentUser?.id;

  bool get isEnabled {
    final uid = _uid;
    return uid != null && (_prefs?.getBool('$_prefix$uid') ?? false);
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _locked = isEnabled;
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedOut && _locked) {
        _locked = false;
        notifyListeners();
      }
    });
  }

  /// Hardware present AND at least one fingerprint/face enrolled.
  Future<bool> get isAvailable async {
    try {
      return await _auth.isDeviceSupported() &&
          await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (e) {
      debugPrint('BiometricService: availability check failed - $e');
      return false;
    }
  }

  Future<bool> _prompt(String reason) async {
    _busy = true;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
    } catch (e) {
      debugPrint('BiometricService: prompt failed - $e');
      return false;
    } finally {
      _busy = false;
    }
  }

  Future<bool> enable() async {
    final uid = _uid;
    if (uid == null || !await isAvailable) return false;
    if (!await _prompt('Confirm to enable biometric unlock')) return false;
    await _prefs?.setBool('$_prefix$uid', true);
    notifyListeners();
    return true;
  }

  Future<void> disable() async {
    final uid = _uid;
    if (uid == null) return;
    await _prefs?.setBool('$_prefix$uid', false);
    _locked = false;
    notifyListeners();
  }

  Future<void> unlock() async {
    if (_busy || !_locked) return;
    if (await _prompt('Unlock Smart Wardrobe')) {
      _locked = false;
      notifyListeners();
    }
  }

  void lock() {
    if (_locked || !isEnabled) return;
    _locked = true;
    notifyListeners();
  }
}