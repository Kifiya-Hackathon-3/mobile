import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../activity/activity_page.dart';
import '../profile/profile_page.dart';
import '../vault/vault_page.dart';
import 'widgets/service_share_bottom_sheet.dart';
import '../../theme/brand_spacing.dart';
import '../../core/services/user_provider.dart';

/// Root shell after onboarding: Vault / Activity / Profile.
class MainAppScreen extends StatefulWidget {
  const MainAppScreen({super.key});

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen> {
  int _index = 0;

  static const _titles = ['Vault', 'Activity', 'Profile'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _WalletAppBar(selectedIndex: _index, tabTitles: _titles),
      body: IndexedStack(
        index: _index,
        children: [
          const VaultPage(),
          const ActivityPage(),
          const ProfilePage(),
        ],
      ),
      bottomNavigationBar: _WalletBottomNav(
        index: _index,
        onSelect: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
      ),
    );
  }
}

String _timeGreeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning,';
  if (hour < 17) return 'Good afternoon,';
  return 'Good evening,';
}

class _WalletAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _WalletAppBar({required this.selectedIndex, required this.tabTitles});

  final int selectedIndex;
  final List<String> tabTitles;

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isVault = selectedIndex == 0;

    return AppBar(
      toolbarHeight: 76,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      automaticallyImplyLeading: false,
      titleSpacing: BrandSpacing.md,
      title: isVault
          ? ListenableBuilder(
              listenable: UserProvider.instance,
              builder: (context, child) {
                final name =
                    UserProvider.instance.userInfo?.firstName ?? 'there';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _timeGreeting(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.45,
                        height: 1.08,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.02,
                        height: 1.25,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              },
            )
          : Text(
              tabTitles[selectedIndex],
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.35,
                height: 1.05,
              ),
              overflow: TextOverflow.ellipsis,
            ),
      actions: [
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text('No new notifications'),
              ),
            );
          },
          icon: Icon(
            Icons.notifications_outlined,
            color: scheme.onSurface.withValues(alpha: 0.92),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: BrandSpacing.md),
          child: IconButton(
            tooltip: 'Share with a service',
            onPressed: () => showServiceShareBottomSheet(context),
            icon: Icon(
              Icons.document_scanner_outlined,
              color: scheme.onSurface.withValues(alpha: 0.92),
            ),
          ),
        ),
      ],
    );
  }
}

class _WalletBottomNav extends StatelessWidget {
  const _WalletBottomNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseNav = Theme.of(context).navigationBarTheme;

    return SafeArea(
      minimum: EdgeInsets.fromLTRB(
        BrandSpacing.md,
        0,
        BrandSpacing.md,
        BrandSpacing.md,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: scheme.outline.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.07),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.05),
              blurRadius: 0,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Material(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.94),
            child: Theme(
              data: Theme.of(context).copyWith(
                navigationBarTheme: baseNav.copyWith(
                  backgroundColor: Colors.transparent,
                ),
              ),
              child: NavigationBar(
                height: 70,
                backgroundColor: Colors.transparent,
                elevation: 0,
                selectedIndex: index,
                onDestinationSelected: onSelect,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.account_balance_wallet_outlined),
                    selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                    label: 'Vault',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded),
                    label: 'Activity',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
