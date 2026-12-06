import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/app_components.dart';
import '../core/widgets/responsive_layout.dart';
import '../core/theme/theme_controller.dart';

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: SafeArea(
        child: ResponsiveLayout(
          maxWidth: 680,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 560;
              return SingleChildScrollView(
                padding: const EdgeInsets.only(top: 12, bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppCard(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 28 : 18,
                        vertical: 24,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: wide ? 46 : 38,
                            backgroundColor: colors.primaryContainer,
                            child: Icon(
                              Icons.person_rounded,
                              size: wide ? 50 : 42,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'QueueLess User',
                                  style:
                                      Theme.of(context).textTheme.titleLarge
                                          ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Manage your requests and preferences',
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppSectionHeader(title: 'Appearance'),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: SwitchListTile(
                          key: ValueKey(themeMode),
                          secondary: AnimatedRotation(
                            turns: isDark ? 0.5 : 0,
                            duration: const Duration(milliseconds: 260),
                            child: Icon(
                              isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: colors.primary,
                            ),
                          ),
                          title: const Text(
                            'Dark mode',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            isDark
                                ? 'Dark appearance enabled'
                                : 'Light appearance enabled',
                          ),
                          value: isDark,
                          onChanged: (value) {
                            ref.read(themeModeProvider.notifier).setTheme(
                                  value ? ThemeMode.dark : ThemeMode.light,
                                );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppSectionHeader(title: 'QueueLess'),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: const [
                          ListTile(
                            leading: Icon(Icons.hourglass_bottom_rounded),
                            title: Text('Offline-first requests'),
                            subtitle: Text(
                              'Requests are saved locally before synchronization.',
                            ),
                          ),
                          Divider(height: 1),
                          ListTile(
                            leading: Icon(Icons.sync_rounded),
                            title: Text('Synchronization'),
                            subtitle: Text(
                              'Failed or pending requests can be retried.',
                            ),
                          ),
                          Divider(height: 1),
                          ListTile(
                            leading: Icon(Icons.info_outline_rounded),
                            title: Text('Version'),
                            subtitle: Text('1.0.0 — RabTech Task 03'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(alpha: 0.55),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusMedium),
                      ),
                      child: Text(
                        'Your time matters. Your queue does not.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
