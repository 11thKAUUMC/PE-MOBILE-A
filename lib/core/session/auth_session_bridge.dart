import 'package:flutter/foundation.dart';

import '../../view_models/auth_view_model.dart';
import 'session_guard.dart';

class AuthSessionBridge extends ChangeNotifier {
  AuthSessionBridge(this._auth) {
    _auth.addListener(_sync);
    _sync();
  }

  final AuthViewModel _auth;
  late final guard = SessionGuard(() {
    final generation = _auth.sessionVersion;
    return (generation: generation, ok: _auth.isSignedIn(generation));
  });

  ({String? email, int generation})? _identity;

  ValueKey<({String? email, int generation})?> get routeKey =>
      ValueKey(_identity);

  void _sync() {
    final session = guard.snapshot();
    final identity = session.ok
        ? (email: _auth.sessionEmail, generation: session.generation)
        : null;
    if (identity == _identity) return;
    _identity = identity;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_sync);
    super.dispose();
  }
}
