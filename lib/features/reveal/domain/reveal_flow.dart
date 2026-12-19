import 'package:flutter/foundation.dart';

import '../../roles/domain/role.dart';

/// How roles are discovered.
enum DeviceMode {
  /// Each player holds their own phone and only sees their own role.
  onePhonePerPlayer,

  /// A single phone goes round the table, one player at a time.
  sharedPhone,
}

/// A player and the role dealt to them.
@immutable
class SeatedPlayer {
  const SeatedPlayer({required this.name, required this.role});

  final String name;
  final Role role;
}

/// Where the reveal is at.
sealed class RevealStep {
  const RevealStep();
}

/// The phone must be handed to [player] before anything is shown.
final class HandOver extends RevealStep {
  const HandOver(this.player);

  final SeatedPlayer player;
}

/// [player] holds the phone and may look at their card.
final class Discover extends RevealStep {
  const Discover(this.player);

  final SeatedPlayer player;
}

/// Everybody knows their role.
final class AllRevealed extends RevealStep {
  const AllRevealed();
}

/// Sequences the secret discovery of roles.
///
/// With [DeviceMode.sharedPhone] every player gets a hand-over step first,
/// so the previous player never sees the next card. With
/// [DeviceMode.onePhonePerPlayer] only the local player is shown.
class RevealFlow extends ChangeNotifier {
  RevealFlow({required this.mode, required List<SeatedPlayer> players})
    : assert(players.isNotEmpty, 'At least one player is needed.'),
      assert(
        mode == DeviceMode.sharedPhone || players.length == 1,
        'On a personal phone, only the local player is revealed.',
      ),
      players = List.unmodifiable(players) {
    _step = _stepFor(0);
  }

  final DeviceMode mode;
  final List<SeatedPlayer> players;

  int _index = 0;
  late RevealStep _step;

  RevealStep get step => _step;

  /// 0-based position of the current player.
  int get index => _index;

  /// The player whose turn it is, or `null` once everyone is done.
  SeatedPlayer? get currentPlayer =>
      _step is AllRevealed ? null : players[_index];

  /// The right player has the phone: let them see their card.
  void confirmHandOver() {
    final step = _step;
    if (step is! HandOver) return;
    _go(Discover(step.player));
  }

  /// The current player has memorised their role.
  void markSeen() {
    if (_step is! Discover) return;
    _index++;
    _go(_stepFor(_index));
  }

  RevealStep _stepFor(int index) {
    if (index >= players.length) return const AllRevealed();
    final player = players[index];
    return switch (mode) {
      DeviceMode.sharedPhone => HandOver(player),
      DeviceMode.onePhonePerPlayer => Discover(player),
    };
  }

  void _go(RevealStep step) {
    _step = step;
    notifyListeners();
  }
}
