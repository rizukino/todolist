import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'celebration.dart';
import 'widgets.dart';

/// Pilih gender -> tema awal. Seluruh aplikasi langsung berganti tema saat dipilih.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store});
  final BeresStore store;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _tried = false;
  late final _name = TextEditingController(text: widget.store.userName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final store = widget.store;
    return Scaffold(
      body: SafeArea(
        child: CenteredBody(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  children: [
                    Text('Beres', style: k.display.copyWith(fontSize: 20, color: k.isDark ? k.primary : k.strong)),
                    const SizedBox(height: 28),
                    Text(
                      'Biar tampilannya pas buat kamu',
                      style: k.display.copyWith(fontSize: k.id == BeresThemeId.tangguh ? 34 : 28, height: 1.1, color: k.ink),
                    ),
                    const SizedBox(height: 8),
                    Text('Tema bisa diganti kapan aja di Saya, gaya bahasanya tetap.', style: TextStyle(color: k.muted, fontSize: 14)),
                    const SizedBox(height: 20),
                    for (final id in BeresThemeId.values) ...[
                      _Option(
                        id: id,
                        selected: store.gender == id,
                        onTap: () {
                          CelebrationLayer.of(context).clear();
                          store.chooseGender(id);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                    BeresCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onChanged: store.setName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          labelText: 'Nama kamu',
                          hintText: 'Misal: Salsa Nabila',
                          labelStyle: TextStyle(color: k.muted),
                          hintStyle: TextStyle(color: k.muted),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    BeresCard(
                      padding: const EdgeInsets.fromLTRB(6, 10, 14, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(BeresCopy.of(k.voice).tryIt, style: TextStyle(fontSize: 12, color: k.muted)),
                          ),
                          Row(
                            children: [
                              BeresCheck(
                                value: _tried,
                                label: 'Minum segelas air',
                                onChanged: (pos) {
                                  setState(() => _tried = !_tried);
                                  if (_tried) CelebrationLayer.of(context).burst(pos);
                                },
                              ),
                              Text(
                                'Minum segelas air',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: _tried ? TextDecoration.lineThrough : null,
                                  color: _tried ? k.muted : k.ink,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: k.strong,
                      foregroundColor: k.onStrong,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    onPressed: store.finishOnboarding,
                    child: const Text('Lanjut'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.id, required this.selected, required this.onTap});
  final BeresThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: k.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(k.radius),
          side: BorderSide(color: selected ? k.primary : k.line, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(k.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: selected ? k.primary : k.muted, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: k.primary, shape: BoxShape.circle),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(id.gender, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      Text('Tema ${id.label}', style: TextStyle(fontSize: 12, color: k.muted)),
                    ],
                  ),
                ),
                ThemeMark(id),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
