import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';

class ClientShell extends StatelessWidget {
  final Widget child;
  const ClientShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) => _AppShell(
    isProvider: false,
    destinations: const [
      '/client',
      '/client/requests',
      '/client/orders',
      '/messages',
      '/profile',
    ],
    pathGroups: const [
      ['/client'],
      ['/client/requests'],
      ['/client/orders', '/client/proposals'],
      ['/messages', '/chat'],
      ['/profile'],
    ],
    child: child,
  );
}

class ProviderShell extends StatelessWidget {
  final Widget child;
  const ProviderShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) => _AppShell(
    isProvider: true,
    destinations: const [
      '/provider',
      '/provider/requests',
      '/provider/orders',
      '/provider/messages',
      '/provider/profile',
    ],
    pathGroups: const [
      ['/provider'],
      ['/provider/requests'],
      ['/provider/orders'],
      ['/provider/messages', '/chat'],
      ['/provider/profile'],
    ],
    child: child,
  );
}

class _AppShell extends StatelessWidget {
  final Widget child;
  final bool isProvider;
  final List<String> destinations;
  final List<List<String>> pathGroups;

  const _AppShell({
    required this.child,
    required this.isProvider,
    required this.destinations,
    required this.pathGroups,
  });

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final index = _indiceParaCaminho(location);
    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: _FloatingNav(
        index: index,
        isProvider: isProvider,
        onTap: (i) => _navegar(context, i),
      ),
    );
  }

  int _indiceParaCaminho(String path) {
    for (var index = 1; index < pathGroups.length; index++) {
      if (pathGroups[index].any(path.startsWith)) {
        return index;
      }
    }
    return 0;
  }

  void _navegar(BuildContext context, int index) {
    if (index >= 0 && index < destinations.length) {
      context.go(destinations[index]);
    }
  }
}

// ── Floating pill navigation bar ───────────────────────────────────────────
class _FloatingNav extends StatelessWidget {
  final int index;
  final bool isProvider;
  final void Function(int) onTap;

  const _FloatingNav({
    required this.index,
    required this.isProvider,
    required this.onTap,
  });

  static const _clientItems = [
    _NavItem(Icons.home_outlined, Icons.home_outlined, 'Início'),
    _NavItem.prancheta('Solicitação'),
    _NavItem.prancheta('OS', selo: true),
    _NavItem(Icons.chat_bubble_outline, Icons.chat_bubble_outline, 'Chat'),
    _NavItem(Icons.person_outline, Icons.person_outline, 'Perfil'),
  ];

  static const _providerItems = [
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavItem.prancheta('Solicitações'),
    _NavItem.prancheta('Minhas OS', selo: true),
    _NavItem(
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
      'Chat',
    ),
    _NavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = isProvider ? _providerItems : _clientItems;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom + 10),
        child: Material(
          color: Colors.white,
          elevation: 3,
          shadowColor: const Color(0x14000000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: Color(0xFFE4E4E0)),
          ),
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: items.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  return SizedBox(
                    width: 58,
                    child: _NavButton(
                      item: item,
                      selected: i == index,
                      onTap: () => onTap(i),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.selected ? AppColors.primary : AppColors.textTertiary;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.item.label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            splashColor: AppColors.primary.withValues(alpha: 0.14),
            highlightColor: AppColors.primary.withValues(alpha: 0.08),
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            child: AnimatedScale(
              scale: _pressed ? 0.94 : 1,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: widget.item.prancheta
                      ? _PranchetaIcon(
                          key: ValueKey(
                            '${widget.selected}-${widget.item.selo}',
                          ),
                          color: color,
                          selo: widget.item.selo,
                        )
                      : Icon(
                          widget.selected
                              ? widget.item.activeIcon!
                              : widget.item.icon!,
                          key: ValueKey(widget.selected),
                          size: 26,
                          color: color,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData? icon;
  final IconData? activeIcon;
  final String label;

  final bool selo;

  const _NavItem(this.icon, this.activeIcon, this.label) : selo = false;

  const _NavItem.prancheta(this.label, {this.selo = false})
    : icon = null,
      activeIcon = null;

  bool get prancheta => icon == null;
}

class _PranchetaIcon extends StatelessWidget {
  final Color color;
  final bool selo;

  const _PranchetaIcon({super.key, required this.color, this.selo = false});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(26),
      painter: _PranchetaPainter(color, selo: selo),
    );
  }
}

class _PranchetaPainter extends CustomPainter {
  final Color color;
  final bool selo;

  const _PranchetaPainter(this.color, {required this.selo});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final board = Path()
      ..moveTo(8.2, 6.2)
      ..lineTo(6.0, 6.2)
      ..arcToPoint(
        const Offset(3.4, 8.8),
        radius: const Radius.circular(2.6),
        clockwise: false,
      )
      ..lineTo(3.4, 18.8)
      ..arcToPoint(
        const Offset(6.0, 21.4),
        radius: const Radius.circular(2.6),
        clockwise: false,
      )
      ..lineTo(selo ? 13.0 : 18.0, 21.4);
    if (!selo) {
      board
        ..arcToPoint(
          const Offset(20.6, 18.8),
          radius: const Radius.circular(2.6),
          clockwise: false,
        )
        ..lineTo(20.6, 8.8);
    } else {
      board
        ..moveTo(20.6, 13.4)
        ..lineTo(20.6, 8.8);
    }
    board
      ..arcToPoint(
        const Offset(18.0, 6.2),
        radius: const Radius.circular(2.6),
        clockwise: false,
      )
      ..lineTo(15.8, 6.2);
    canvas.drawPath(board, stroke);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8.3, 2.3, 7.4, 5.1),
        const Radius.circular(1.8),
      ),
      stroke,
    );
    canvas.drawCircle(
      const Offset(12, 4.7),
      1.05,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );

    for (var i = 0; i < 3; i++) {
      final y = 10.1 + i * 3.7;
      final check = Path()
        ..moveTo(6.3, y + 1.15)
        ..lineTo(7.35, y + 2.2)
        ..lineTo(9.15, y + 0.25);
      canvas.drawPath(check, stroke);
      final lineEnd = !selo
          ? 17.4
          : i == 2
          ? 12.6
          : i == 1
          ? 15.4
          : 17.4;
      canvas.drawLine(Offset(11.2, y + 1.2), Offset(lineEnd, y + 1.2), stroke);
    }

    if (!selo) return;
    canvas.drawCircle(const Offset(17.4, 17.6), 4.6, stroke);
    canvas.drawPath(
      Path()
        ..moveTo(15.3, 17.7)
        ..lineTo(16.8, 19.3)
        ..lineTo(19.7, 15.7),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _PranchetaPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selo != selo;
}
