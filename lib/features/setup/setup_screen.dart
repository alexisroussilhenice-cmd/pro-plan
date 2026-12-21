import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/gold_button.dart';
import '../../core/widgets/night_sky.dart';
import '../game/domain/setup.dart';
import '../game/presentation/village_circle.dart';
import '../roles/data/role_catalog.dart';
import '../roles/domain/role.dart';

/// Everything chosen before the cards are dealt.
typedef GameSettings = ({
  List<String> names,
  Composition composition,
  Narrator narrator,
});

/// Names of the players, cards in the deck and who leads the game.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onDeal, this.initial});

  final ValueChanged<GameSettings> onDeal;
  final GameSettings? initial;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  static const _namesKey = 'player_names';

  final List<TextEditingController> _names = [];
  final List<FocusNode> _focus = [];
  late Composition _composition;
  bool _customised = false;
  Narrator _narrator = Narrator.app;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      initial.names.forEach(_addField);
      _composition = initial.composition;
      _narrator = initial.narrator;
      _customised = true;
    } else {
      for (var i = 0; i < 5; i++) {
        _addField('');
      }
      _composition = Composition.suggested(5);
      _restoreNames();
    }
  }

  Future<void> _restoreNames() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_namesKey);
      if (!mounted || saved == null || saved.isEmpty) return;
      setState(() {
        for (final c in _names) {
          c.dispose();
        }
        for (final f in _focus) {
          f.dispose();
        }
        _names.clear();
        _focus.clear();
        saved.forEach(_addField);
        _composition = Composition.suggested(_names.length);
      });
    } catch (_) {}
  }

  void _addField(String text) {
    _names.add(TextEditingController(text: text));
    _focus.add(FocusNode());
  }

  @override
  void dispose() {
    for (final c in _names) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  int get _count => _names.length;

  void _resized() {
    if (!_customised) _composition = Composition.suggested(_count);
  }

  void _add() {
    if (_count >= Composition.maxPlayers) return;
    setState(() {
      _addField('');
      _resized();
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focus.last.requestFocus(),
    );
  }

  void _removeAt(int i) {
    setState(() {
      _names.removeAt(i).dispose();
      _focus.removeAt(i).dispose();
      _resized();
    });
  }

  List<String> get _finalNames => [
    for (var i = 0; i < _count; i++)
      _names[i].text.trim().isEmpty ? 'Joueur ${i + 1}' : _names[i].text.trim(),
  ];

  String? get _problem {
    final names = _finalNames.map((n) => n.toLowerCase()).toList();
    if (names.toSet().length != names.length) {
      return 'Deux joueurs ont le même prénom.';
    }
    return _composition.problem(_count);
  }

  Future<void> _deal() async {
    final names = _finalNames;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_namesKey, names);
    } catch (_) {}
    widget.onDeal((
      names: names,
      composition: _composition,
      narrator: _narrator,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    return Scaffold(
      body: NightSky(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back, color: AppColors.gold),
                    ),
                    const Expanded(
                      child: Text(
                        'Nouvelle partie',
                        textAlign: TextAlign.center,
                        style: AppText.title,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                  children: [
                    _Section('LES JOUEURS · $_count'),
                    for (var i = 0; i < _count; i++) _nameRow(i),
                    if (_count < Composition.maxPlayers)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _add,
                          icon: const Icon(Icons.add, color: AppColors.gold),
                          label: Text(
                            'Ajouter un joueur',
                            style: AppText.body.copyWith(
                              color: AppColors.goldLight,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),
                    const _Section('LES CARTES'),
                    _stepper(),
                    for (final id in specialRoles) _special(id),
                    _villagersLine(),
                    const SizedBox(height: 22),
                    const _Section('LE MENEUR'),
                    _narratorChoice(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
                child: Column(
                  children: [
                    if (problem != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          problem,
                          style: AppText.body.copyWith(
                            color: const Color(0xFFE46A6F),
                          ),
                        ),
                      ),
                    GoldButton(
                      label: 'Distribuer les rôles',
                      onPressed: problem == null ? _deal : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameRow(int i) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: seatColors[i % seatColors.length],
            ),
            child: Text(
              '${i + 1}',
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w700,
                color: AppColors.night,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _names[i],
              focusNode: _focus[i],
              textCapitalization: TextCapitalization.words,
              textInputAction: i == _count - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
              maxLength: 14,
              onChanged: (_) => setState(() {}),
              style: AppText.body.copyWith(
                fontSize: 17,
                color: AppColors.parchment,
              ),
              decoration: InputDecoration(
                hintText: 'Joueur ${i + 1}',
                counterText: '',
                isDense: true,
                hintStyle: AppText.body.copyWith(
                  color: AppColors.inkMuted.withValues(alpha: 0.5),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: AppColors.gold.withValues(alpha: 0.3),
                  ),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.gold),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Retirer',
            onPressed: _count > Composition.minPlayers
                ? () => _removeAt(i)
                : null,
            icon: Icon(
              Icons.close,
              size: 20,
              color: AppColors.inkMuted.withValues(
                alpha: _count > Composition.minPlayers ? 0.8 : 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepper() {
    final w = _composition.wolves;
    void set(int value) => setState(() {
      _customised = true;
      _composition = _composition.copyWith(wolves: value);
    });
    return _RoleRow(
      role: RoleCatalog.byId(RoleId.werewolf),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: w > 1 ? () => set(w - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.gold,
          ),
          Text('$w', style: AppText.title.copyWith(fontSize: 22)),
          IconButton(
            onPressed: (w + 1) * 2 < _count ? () => set(w + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
            color: AppColors.gold,
          ),
        ],
      ),
    );
  }

  Widget _special(RoleId id) {
    final on = _composition.specials.contains(id);
    return _RoleRow(
      role: RoleCatalog.byId(id),
      trailing: Switch(
        value: on,
        activeThumbColor: AppColors.night,
        activeTrackColor: AppColors.gold,
        onChanged: (value) => setState(() {
          _customised = true;
          final s = {..._composition.specials};
          value ? s.add(id) : s.remove(id);
          _composition = _composition.copyWith(specials: s);
        }),
      ),
    );
  }

  Widget _villagersLine() {
    final v = _composition.villagers(_count);
    return _RoleRow(
      role: RoleCatalog.byId(RoleId.villager),
      trailing: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Text(
          '${v < 0 ? 0 : v}',
          style: AppText.title.copyWith(fontSize: 22),
        ),
      ),
    );
  }

  Widget _narratorChoice() {
    Widget option(Narrator n, String title, String text, IconData icon) {
      final on = _narrator == n;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _narrator = n),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: on
                  ? AppColors.gold.withValues(alpha: 0.14)
                  : Colors.transparent,
              border: Border.all(
                color: on
                    ? AppColors.gold
                    : AppColors.gold.withValues(alpha: 0.25),
                width: on ? 1.6 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(icon, color: AppColors.gold),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: AppText.body.copyWith(
                    color: AppColors.parchment,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        option(
          Narrator.app,
          'L\'appli',
          'Le téléphone parle. Tout le monde joue.',
          Icons.record_voice_over,
        ),
        const SizedBox(width: 12),
        option(
          Narrator.human,
          'Un humain',
          'Il lit l\'écran et ne joue pas.',
          Icons.person,
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(label, style: AppText.eyebrow),
  );
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({required this.role, required this.trailing});

  final Role role;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              role.illustration,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              cacheWidth: 120,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.name,
                  style: AppText.body.copyWith(
                    color: AppColors.parchment,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  role.power,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
