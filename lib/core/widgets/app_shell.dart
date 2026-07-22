import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';

class ClientShell extends StatelessWidget {
  final Widget child;
  const ClientShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final index = _indexForPath(location);
    return Scaffold(
      body: child,
      bottomNavigationBar: _FloatingNav(
        index: index,
        isProvider: false,
        onTap: (i) => _navigate(context, i),
      ),
    );
  }

  int _indexForPath(String path) {
    if (path.startsWith('/client/requests')) {
      return 1;
    }
    if (path.startsWith('/client/orders') ||
        path.startsWith('/client/proposals')) {
      return 2;
    }
    if (path.startsWith('/messages') || path.startsWith('/chat')) return 3;
    if (path.startsWith('/profile') ||
        path.startsWith('/client/payments') ||
        path.startsWith('/client/cards')) {
      return 4;
    }
    return 0;
  }

  void _navigate(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/client');
      case 1:
        context.go('/client/requests');
      case 2:
        context.go('/client/orders');
      case 3:
        context.go('/messages');
      case 4:
        context.go('/profile');
    }
  }
}

class ProviderShell extends StatelessWidget {
  final Widget child;
  const ProviderShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final index = _indexForPath(location);
    return Scaffold(
      body: child,
      bottomNavigationBar: _FloatingNav(
        index: index,
        isProvider: true,
        onTap: (i) => _navigate(context, i),
      ),
    );
  }

  int _indexForPath(String path) {
    if (path.startsWith('/provider/requests')) return 1;
    if (path.startsWith('/provider/orders')) return 2;
    if (path.startsWith('/provider/messages') || path.startsWith('/chat')) {
      return 3;
    }
    if (path.startsWith('/provider/profile')) return 4;
    return 0;
  }

  void _navigate(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/provider');
      case 1:
        context.go('/provider/requests');
      case 2:
        context.go('/provider/orders');
      case 3:
        context.go('/provider/messages');
      case 4:
        context.go('/provider/profile');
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
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavItem(Icons.list_alt_outlined, Icons.list_alt_rounded, 'Solicitação'),
    _NavItem(Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'OS'),
    _NavItem(
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
      'Chat',
    ),
    _NavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
  ];

  static const _providerItems = [
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavItem(Icons.list_alt_outlined, Icons.list_alt_rounded, 'Solicitações'),
    _NavItem(
      Icons.receipt_long_outlined,
      Icons.receipt_long_rounded,
      'Minhas OS',
    ),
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
    final bottom = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, (bottom > 0 ? bottom : 16)),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: items.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;

            return Expanded(
              child: _NavButton(
                item: item,
                selected: i == index,
                onTap: () => onTap(i),
              ),
            );
          }).toList(),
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    widget.selected ? widget.item.activeIcon : widget.item.icon,
                    key: ValueKey(widget.selected),
                    size: 22,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: widget.selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: color,
                    letterSpacing: 0.2,
                  ),
                  child: Text(widget.item.label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem(this.icon, this.activeIcon, this.label);
}
