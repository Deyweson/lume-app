import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../data/repositories/settings_repository.dart';
import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';

/// Folha inferior do Stitch: alça, título com subtítulo, botão de fechar e conteúdo.
class LumeSheet extends StatelessWidget {
  const LumeSheet({super.key, this.title, required this.subtitle, required this.children, this.showClose = true});

  /// Sem título, a folha mostra só o subtítulo.
  final String? title;
  final bool showClose;
  final String subtitle;
  final List<Widget> children;

  /// Abre a folha como uma gaveta que sobe de baixo para cima. Tocar fora ou
  /// arrastar para baixo fecha, e ela desce pelo mesmo caminho.
  static Future<T?> show<T>(Widget sheet) {
    return showGeneralDialog<T>(
      context: Get.context!,
      barrierDismissible: true,
      barrierLabel: 'Fechar',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (context, _, _) {
        // Lido aqui para a folha acompanhar a troca de tema enquanto está aberta.
        final scheme = Theme.of(context).colorScheme;
        return Align(
          alignment: Alignment.bottomCenter,
          child: _DragToDismiss(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.92,
                maxWidth: Responsive.contentMaxWidth,
              ),
              child: Material(
                color: scheme.surface,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: RepaintBoundary(child: sheet),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      // A gaveta sobe de baixo: o recuo da barra de status não vale aqui e afastava a alça da borda.
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: scheme.outline, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      if (title case final title?) Text(title, style: text.headlineMedium),
                      Text(subtitle, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (showClose)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close, size: 20),
                    style: IconButton.styleFrom(minimumSize: const Size(36, 36), fixedSize: const Size(36, 36)),
                  ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Fecha a folha só se ela ainda estiver na frente: depois de um toque duplo, ou de a pessoa
/// fechá-la enquanto algo era gravado, um segundo pop fecharia a tela de baixo.
void _closeSheet(BuildContext context) {
  if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop();
}

/// Cores do miniatura de cada tema, como no Stitch.
class _Swatch {
  const _Swatch(this.background, this.title, this.subtitle, this.accent);
  final Color background;
  final Color title;
  final Color subtitle;
  final Color accent;
}

const _swatches = {
  AppThemeMode.light: _Swatch(Color(0xFFFAF9F6), Color(0xFF1B1C1A), Color(0xFF57423C), Color(0xFFFD8A42)),
  AppThemeMode.sepia: _Swatch(Color(0xFFF4ECD8), Color(0xFF433422), Color(0xFF6E5840), Color(0xFFC26A2B)),
  AppThemeMode.dark: _Swatch(Color(0xFF141311), Color(0xFFE4E2DF), Color(0xFFA69D98), Color(0xFFAB4C00)),
};

const _themeHints = {
  AppThemeMode.light: 'Papel suave para leitura diurna',
  AppThemeMode.sepia: 'Tom quente que reduz o cansaço visual',
  AppThemeMode.dark: 'Fundo escuro para ambientes com pouca luz',
};

/// Escolha do tema: marca uma opção e só vale ao tocar em "Aplicar tema".
class ThemeSheet extends StatefulWidget {
  const ThemeSheet({super.key, required this.current, required this.onApply});

  final AppThemeMode current;
  final Future<void> Function(AppThemeMode mode) onApply;

  @override
  State<ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<ThemeSheet> {
  late AppThemeMode _selected = widget.current;
  bool _applying = false;

  Future<void> _apply() async {
    if (_applying) return;
    _applying = true;
    await widget.onApply(_selected);
    if (mounted) _closeSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return LumeSheet(
      showClose: false,
      subtitle: 'Escolha a aparência da interface e do leitor',
      children: [
        RadioGroup<AppThemeMode>(
          groupValue: _selected,
          onChanged: (value) => setState(() => _selected = value ?? _selected),
          child: Column(
            spacing: 8,
            children: [
              for (final mode in AppThemeMode.values)
                _ThemeOption(
                  mode: mode,
                  selected: mode == _selected,
                  onTap: () => setState(() => _selected = mode),
                  text: text,
                  scheme: scheme,
                ),
            ],
          ),
        ),
        FilledButton(
          onPressed: _apply,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
          child: const Text('Aplicar tema'),
        ),
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.mode,
    required this.selected,
    required this.onTap,
    required this.text,
    required this.scheme,
  });

  final AppThemeMode mode;
  final bool selected;
  final VoidCallback onTap;
  final TextTheme text;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final swatch = _swatches[mode]!;
    Widget bar(double width, double height, Color color) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 16,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: swatch.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [bar(20, 4, swatch.title), bar(28, 4, swatch.subtitle), bar(16, 6, swatch.accent)],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(mode.label, style: text.titleMedium),
                      Text(_themeHints[mode]!, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 22,
                  color: selected ? scheme.primary : scheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lembrete de meta diária: liga/desliga, horário e dias da semana.
class ReminderSheet extends StatefulWidget {
  const ReminderSheet({super.key, required this.current, required this.onSave, required this.onAllowNotifications});

  final ReminderSettings current;
  final Future<void> Function(ReminderSettings value) onSave;

  /// Pede a permissão do sistema ao ligar o lembrete; falso se o usuário negou.
  final Future<bool> Function() onAllowNotifications;

  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  static const _presets = [(8, 0), (12, 30), (20, 0), (21, 30)];
  static const _dayInitials = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
  static const _dayNames = [
    'Domingo',
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
  ];

  late bool _enabled = widget.current.enabled;
  late int _hour = widget.current.hour;
  late int _minute = widget.current.minute;
  late final Set<int> _days = {...widget.current.days};

  bool _asking = false;
  bool _saving = false;

  static String _two(int value) => value.toString().padLeft(2, '0');

  Future<void> _save() async {
    if (_saving || (_enabled && _days.isEmpty)) return;
    _saving = true;
    await widget.onSave(ReminderSettings(enabled: _enabled, hour: _hour, minute: _minute, days: _days));
    if (mounted) _closeSheet(context);
  }

  Future<void> _toggle(bool value) async {
    // Um segundo pedido de permissão com o primeiro aberto gera exceção no Android.
    if (_asking) return;
    _asking = true;
    // Só liga se o Android deixar notificar; senão o interruptor volta para desligado.
    final allowed = !value || await widget.onAllowNotifications();
    _asking = false;
    if (mounted) setState(() => _enabled = value && allowed);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final digits = AppTheme.mono(context, color: scheme.onSurface).copyWith(fontSize: 32, height: 1);

    Widget arrow(IconData icon, String label, VoidCallback onTap) => IconButton(
      onPressed: onTap,
      tooltip: label,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(fixedSize: const Size(36, 32), minimumSize: const Size(36, 32)),
    );

    Widget column(String value, VoidCallback up, VoidCallback down, String what) => Column(
      spacing: 4,
      children: [
        arrow(Icons.keyboard_arrow_up, 'Aumentar $what', up),
        Text(value, style: digits),
        arrow(Icons.keyboard_arrow_down, 'Diminuir $what', down),
      ],
    );

    return LumeSheet(
      showClose: false,
      subtitle: 'Receba um aviso para manter sua sequência de leitura',
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            spacing: 8,
            children: [
              Icon(Icons.notifications_active_outlined, size: 22, color: scheme.secondary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text('Notificação diária', style: text.titleMedium),
                    Text(
                      'Avisar se a meta ainda não foi batida',
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Switch(value: _enabled, onChanged: _toggle),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const LumeLabel('Horário do lembrete'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 20,
                children: [
                  column(
                    _two(_hour),
                    () => setState(() => _hour = (_hour + 1) % 24),
                    () => setState(() => _hour = (_hour + 23) % 24),
                    'hora',
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(':', style: digits.copyWith(fontSize: 28, color: scheme.onSurfaceVariant)),
                  ),
                  column(
                    _two(_minute),
                    () => setState(() => _minute = (_minute + 15) % 60),
                    () => setState(() => _minute = (_minute + 45) % 60),
                    'minuto',
                  ),
                ],
              ),
            ),
            Row(
              spacing: 4,
              children: [
                for (final (hour, minute) in _presets)
                  Expanded(
                    child: _Chip(
                      label: '${_two(hour)}:${_two(minute)}',
                      selected: hour == _hour && minute == _minute,
                      mono: true,
                      onTap: () => setState(() {
                        _hour = hour;
                        _minute = minute;
                      }),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const LumeLabel('Repetir nos dias'),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var day = 0; day < 7; day++)
                  Semantics(
                    label: _dayNames[day],
                    selected: _days.contains(day),
                    button: true,
                    child: Material(
                      color: _days.contains(day) ? scheme.primary : scheme.surfaceContainerLow,
                      shape: CircleBorder(
                        side: _days.contains(day) ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _days.contains(day) ? _days.remove(day) : _days.add(day)),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Center(
                            child: Text(
                              _dayInitials[day],
                              style: text.labelSmall?.copyWith(
                                color: _days.contains(day) ? scheme.onPrimary : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
          child: const Text('Salvar lembrete'),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.mono = false});

  final String label;
  final bool selected;
  final bool mono;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainerLow,
      shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: AppTheme.mono(context, color: color)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deixa arrastar a gaveta para baixo: passando de um terço da altura, ou com um
/// arremesso, ela fecha a partir de onde está; senão volta para o lugar.
class _DragToDismiss extends StatefulWidget {
  const _DragToDismiss({required this.child});

  final Widget child;

  @override
  State<_DragToDismiss> createState() => _DragToDismissState();
}

class _DragToDismissState extends State<_DragToDismiss> with SingleTickerProviderStateMixin {
  late final AnimationController _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
    ..addListener(() => setState(() => _dy = _from * (1 - Curves.easeOut.transform(_back.value))));
  double _dy = 0;
  double _from = 0;

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _end(double velocity) {
    final height = context.size?.height ?? 1;
    if (velocity > 700 || _dy > height / 3) {
      _closeSheet(context);
    } else {
      _from = _dy;
      _back.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onVerticalDragStart: (_) => _back.stop(),
    onVerticalDragUpdate: (details) => setState(() => _dy = (_dy + details.delta.dy).clamp(0, double.infinity)),
    onVerticalDragEnd: (details) => _end(details.velocity.pixelsPerSecond.dy),
    child: Transform.translate(offset: Offset(0, _dy), child: widget.child),
  );
}
