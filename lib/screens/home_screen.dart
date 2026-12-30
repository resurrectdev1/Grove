import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:grove/l10n/app_localizations.dart';
import 'package:grove/models/grove_models.dart';
import 'package:grove/painters/fractal_tree_painter.dart';
import 'package:grove/providers/grove_model.dart';
import 'package:grove/providers/grove_settings.dart';
import 'package:grove/services/grove_biometrics.dart';
import 'package:grove/theme/grove_theme.dart';
import 'package:grove/theme/motion.dart';
import 'package:grove/theme/transitions.dart';
import 'package:grove/widgets/accent_picker_sheet.dart';
import 'package:grove/widgets/add_habit_sheet.dart';
import 'package:grove/widgets/habit_card.dart';
import 'package:grove/widgets/onboarding_sheet.dart';
import 'package:grove/widgets/press_scale.dart';
import 'package:grove/widgets/reveal.dart';

class GroveHomeScreen extends StatefulWidget {
  const GroveHomeScreen({super.key});
  @override
  State<GroveHomeScreen> createState() => _GroveHomeScreenState();
}

class _GroveHomeScreenState extends State<GroveHomeScreen> {
  final EntranceTracker _entrance = EntranceTracker();
  LayoutMode? _lastLayoutMode;

  final _scrollCtrl = FixedExtentScrollController();
  late PageController _carouselCtrl;
  int _selectedIdx = 0;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _carouselCtrl = PageController(viewportFraction: 0.82);
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _appVersion = info.version);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = context.read<GroveSettings>();
      if (!settings.onboardingDone) {
        _showOnboarding();
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _carouselCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<GroveModel>().habits;
    final settings = context.watch<GroveSettings>();
    final theme = settings.theme;
    final l10n = AppLocalizations.of(context);

    if (habits.isNotEmpty && _selectedIdx >= habits.length) {
      _selectedIdx = habits.length - 1;
    }

    if (_lastLayoutMode != settings.layoutMode) {
      _lastLayoutMode = settings.layoutMode;
      _entrance.reset();
    }
    _entrance.sync(habits.map((h) => h.id));

    return Scaffold(
      backgroundColor: theme.bg,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: IconButton(
            icon: Icon(
              Icons.info_outline_rounded,
              color: theme.textSecondary,
              size: 20,
            ),
            onPressed: () => _showAboutSheet(context),
          ),
        ),
        title: Text(
          l10n.appTagline,
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w400,
            letterSpacing: 8,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton(
              icon: Icon(
                Icons.settings_outlined,
                color: theme.textSecondary,
                size: 20,
              ),
              onPressed: () => _showSettingsHub(context),
            ),
          ),
        ],
      ),
      body: habits.isEmpty
          ? _emptyState(theme, l10n)
          : _buildLayoutEngine(habits, settings.layoutMode, theme),
      floatingActionButton: _fab(context, theme, l10n),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  void _showOnboarding() {
    final settingsProvider = context.read<GroveSettings>();
    showModalBottomSheet(
      sheetAnimationStyle: Motion.sheet,
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => const OnboardingSheet(),
    ).then((_) {
      settingsProvider.completeOnboarding();
    });
  }

  void _showAboutSheet(BuildContext ctx) {
    final theme = ctx.read<GroveSettings>().theme;
    final bottomPad = MediaQuery.of(ctx).padding.bottom;
    final l10n = AppLocalizations.of(ctx);

    showModalBottomSheet(
      sheetAnimationStyle: Motion.sheet,
      context: ctx,
      backgroundColor: theme.surfaceHigh,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textMuted.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grove',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      l10n.versionLabel(
                        _appVersion.isEmpty ? '...' : _appVersion,
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              l10n.groveDescription,
              style: TextStyle(
                fontSize: 13,
                color: theme.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.links,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: theme.textMuted,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            _AboutLinkTile(
              icon: Icons.code_rounded,
              iconColor: theme.textPrimary,
              label: l10n.github,
              sublabel: l10n.githubSubtitle,
              url: 'https://github.com/resurrectdev1/Grove',
              theme: theme,
            ),
            const SizedBox(height: 10),
            _AboutLinkTile(
              icon: Icons.coffee_rounded,
              iconColor: const Color(0xFFFFDD57),
              label: l10n.buyMeCoffee,
              sublabel: l10n.buyMeCoffeeSubtitle,
              url: 'https://buymeacoffee.com/resurrect',
              theme: theme,
            ),
            const SizedBox(height: 10),
            _AboutLinkTile(
              icon: Icons.favorite_rounded,
              iconColor: const Color(0xFFEF5350),
              label: l10n.needHelp,
              sublabel: l10n.needHelpSubtitle,
              url: 'https://findahelpline.com',
              theme: theme,
            ),
            const SizedBox(height: 24),
            Text(
              l10n.madeWith,
              style: TextStyle(fontSize: 10, color: theme.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayoutEngine(
    List<HabitTree> habits,
    LayoutMode mode,
    GroveTheme theme,
  ) {
    switch (mode) {
      case LayoutMode.verticalWheel:
        return _buildVerticalWheel(habits, theme);
      case LayoutMode.horizontalCarousel:
        return _buildHorizontalCarousel(habits, theme);
      case LayoutMode.compactGrid:
        return _buildCompactGrid(habits, theme);
      case LayoutMode.compactList:
        return _buildCompactList(habits, theme);
    }
  }

  Widget _buildVerticalWheel(List<HabitTree> habits, GroveTheme theme) => Stack(
    children: [
      ListWheelScrollView.useDelegate(
        controller: _scrollCtrl,
        itemExtent: 390,
        diameterRatio: 2.4,
        perspective: 0.0025,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (i) {
          setState(() => _selectedIdx = i);
          HapticFeedback.selectionClick();
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: habits.length,
          builder: (ctx, i) => StaggeredEntrance(
            tracker: _entrance,
            id: habits[i].id,
            child: HabitCard(
              habit: habits[i],
              isSelected: i == _selectedIdx,
              layoutMode: LayoutMode.verticalWheel,
            ),
          ),
        ),
      ),
      _fade(theme, top: true),
      _fade(theme, top: false),
    ],
  );

  Widget _buildHorizontalCarousel(List<HabitTree> habits, GroveTheme theme) =>
      PageView.builder(
        controller: _carouselCtrl,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (i) {
          setState(() => _selectedIdx = i);
          HapticFeedback.selectionClick();
        },
        itemCount: habits.length,
        itemBuilder: (ctx, i) => AnimatedBuilder(
          animation: _carouselCtrl,
          builder: (ctx, child) {
            double value = 1.0;
            if (_carouselCtrl.hasClients &&
                _carouselCtrl.position.haveDimensions) {
              final page = _carouselCtrl.page;
              if (page != null) {
                value = page - i;
                value = (1 - (value.abs() * 0.15)).clamp(0.0, 1.0);
              }
            }
            return Center(
              child: SizedBox(
                height: Curves.easeOut.transform(value) * 440,
                child: child,
              ),
            );
          },
          child: StaggeredEntrance(
            tracker: _entrance,
            id: habits[i].id,
            child: HabitCard(
              habit: habits[i],
              isSelected: i == _selectedIdx,
              layoutMode: LayoutMode.horizontalCarousel,
            ),
          ),
        ),
      );

  Widget _buildCompactGrid(List<HabitTree> habits, GroveTheme theme) =>
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(top: 16, bottom: 120),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: habits.length,
            itemBuilder: (ctx, i) => StaggeredEntrance(
              tracker: _entrance,
              id: habits[i].id,
              child: HabitCard(
                habit: habits[i],
                isSelected: true,
                layoutMode: LayoutMode.compactGrid,
              ),
            ),
          ),
        ),
      );

  Widget _buildCompactList(List<HabitTree> habits, GroveTheme theme) =>
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(top: 16, bottom: 120),
            itemCount: habits.length,
            itemBuilder: (ctx, i) => StaggeredEntrance(
              tracker: _entrance,
              id: habits[i].id,
              child: HabitCard(
                habit: habits[i],
                isSelected: true,
                layoutMode: LayoutMode.compactList,
              ),
            ),
          ),
        ),
      );

  void _showReorderSheet(BuildContext ctx) {
    final model = ctx.read<GroveModel>();
    final settings = ctx.read<GroveSettings>();
    final theme = settings.theme;
    final bottomPad = MediaQuery.of(ctx).padding.bottom;
    final l10n = AppLocalizations.of(ctx);

    showModalBottomSheet(
      sheetAnimationStyle: Motion.sheet,
      context: ctx,
      backgroundColor: theme.surfaceHigh,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setSheet) {
          final habits = model.habits.toList();
          return SizedBox(
            height: MediaQuery.of(sheetCtx).size.height * 0.75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.textMuted.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            l10n.reorderGrove,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: theme.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            l10n.holdDragToReorder,
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.textMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + bottomPad),
                    itemCount: habits.length,
                    onReorderItem: (oldIndex, newIndex) {
                      model.reorderHabits(oldIndex, newIndex);
                      HapticFeedback.selectionClick();
                      setSheet(() {});
                    },
                    itemBuilder: (_, i) {
                      final h = habits[i];
                      return Container(
                        key: ValueKey(h.id),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: h.color.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: h.color,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: h.color.withValues(alpha: 0.5),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                h.name,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              l10n.dayCount(h.daysElapsed),
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              Icons.drag_handle_rounded,
                              color: theme.textMuted,
                              size: 22,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showSettingsHub(BuildContext ctx) {
    final model = ctx.read<GroveModel>();
    final bottomPad = MediaQuery.of(ctx).padding.bottom;

    showModalBottomSheet(
      sheetAnimationStyle: Motion.sheet,
      context: ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => Consumer<GroveSettings>(
        builder: (_, settings, _) {
          final l10n = AppLocalizations.of(sheetCtx);
          return Container(
            decoration: BoxDecoration(
              color: settings.theme.surfaceHigh,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: settings.theme.textMuted.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.settingsHub,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: settings.theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    l10n.layoutArchitecture,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: settings.theme.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _LayoutButton(
                        label: l10n.layoutWheel,
                        icon: Icons.view_day,
                        isSelected:
                            settings.layoutMode == LayoutMode.verticalWheel,
                        theme: settings.theme,
                        onTap: () {
                          settings.setLayoutMode(LayoutMode.verticalWheel);
                          HapticFeedback.selectionClick();
                          Navigator.pop(sheetCtx);
                        },
                      ),
                      const SizedBox(width: 8),
                      _LayoutButton(
                        label: l10n.layoutCarousel,
                        icon: Icons.view_carousel,
                        isSelected:
                            settings.layoutMode ==
                            LayoutMode.horizontalCarousel,
                        theme: settings.theme,
                        onTap: () {
                          settings.setLayoutMode(LayoutMode.horizontalCarousel);
                          HapticFeedback.selectionClick();
                          Navigator.pop(sheetCtx);
                        },
                      ),
                      const SizedBox(width: 8),
                      _LayoutButton(
                        label: l10n.layoutGrid,
                        icon: Icons.grid_view,
                        isSelected:
                            settings.layoutMode == LayoutMode.compactGrid,
                        theme: settings.theme,
                        onTap: () {
                          settings.setLayoutMode(LayoutMode.compactGrid);
                          HapticFeedback.selectionClick();
                          Navigator.pop(sheetCtx);
                        },
                      ),
                      const SizedBox(width: 8),
                      _LayoutButton(
                        label: l10n.layoutList,
                        icon: Icons.list,
                        isSelected:
                            settings.layoutMode == LayoutMode.compactList,
                        theme: settings.theme,
                        onTap: () {
                          settings.setLayoutMode(LayoutMode.compactList);
                          HapticFeedback.selectionClick();
                          Navigator.pop(sheetCtx);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      _showReorderSheet(ctx);
                    },
                    icon: Icon(
                      Icons.swap_vert_rounded,
                      size: 16,
                      color: settings.theme.textSecondary,
                    ),
                    label: Text(
                      l10n.reorderGrove,
                      style: TextStyle(color: settings.theme.textPrimary),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(
                        color: settings.theme.textMuted.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  Text(
                    l10n.renderThemes,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: settings.theme.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<GroveThemeMode>(
                    groupValue: settings.themeMode,
                    onChanged: (val) {
                      if (val != null) settings.setThemeMode(val);
                      HapticFeedback.selectionClick();
                    },
                    child: Column(
                      children: GroveThemeMode.values.map((mode) {
                        final labels = {
                          GroveThemeMode.forestDark: l10n.themeForestDark,
                          GroveThemeMode.amoledBlack: l10n.themeAmoledBlack,
                          GroveThemeMode.whiteMinimal: l10n.themeWhiteMinimal,
                        };
                        return RadioListTile<GroveThemeMode>(
                          value: mode,
                          activeColor: settings.theme.primary,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            labels[mode]!,
                            style: TextStyle(color: settings.theme.textPrimary),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  if (settings.hasDynamicColors || settings.materialYou)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l10n.themeMaterialYou,
                        style: TextStyle(color: settings.theme.textPrimary),
                      ),
                      activeThumbColor: settings.theme.primary,
                      value: settings.materialYou,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        settings.setMaterialYou(val);
                      },
                    ),

                  const SizedBox(height: 8),
                  Opacity(
                    opacity: (settings.materialYou && settings.hasDynamicColors)
                        ? 0.5
                        : 1,
                    child: GestureDetector(
                      onTap: (settings.materialYou && settings.hasDynamicColors)
                          ? null
                          : () => _showAccentPicker(sheetCtx, settings),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: settings.theme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: settings.theme.textMuted.withValues(
                              alpha: 0.25,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: settings.theme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: settings.theme.textMuted.withValues(
                                    alpha: 0.3,
                                  ),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: settings.theme.primary.withValues(
                                      alpha: 0.45,
                                    ),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.customAccentColor,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: settings.theme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    (settings.materialYou &&
                                            settings.hasDynamicColors)
                                        ? l10n.themeMaterialYou
                                        : settings.customAccent != null
                                        ? '#${settings.customAccent!.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'
                                        : l10n.customAccentDefault,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: settings.theme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: settings.theme.textMuted,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Divider(height: 32),

                  Text(
                    l10n.privacyNotifications,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: settings.theme.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.milestoneNotifications,
                      style: TextStyle(
                        color: settings.theme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      l10n.milestoneNotificationsSubtitle,
                      style: TextStyle(
                        color: settings.theme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                    activeThumbColor: settings.theme.primary,
                    value: settings.milestoneNotifications,
                    onChanged: (val) async {
                      unawaited(HapticFeedback.selectionClick());
                      await settings.setMilestoneNotifications(val);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.dailyReminderSetting,
                      style: TextStyle(
                        color: settings.theme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      l10n.dailyReminderSettingSubtitle,
                      style: TextStyle(
                        color: settings.theme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                    activeThumbColor: settings.theme.primary,
                    value: settings.dailyReminder,
                    onChanged: (val) async {
                      unawaited(HapticFeedback.selectionClick());
                      if (val) {
                        final picked = await showTimePicker(
                          context: sheetCtx,
                          initialTime:
                              settings.dailyReminderTime ??
                              const TimeOfDay(hour: 9, minute: 0),
                        );
                        if (picked != null) {
                          await settings.setDailyReminder(true, picked);
                        }
                      } else {
                        await settings.setDailyReminder(false, null);
                      }
                    },
                  ),
                  if (settings.dailyReminder &&
                      settings.dailyReminderTime != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 16, bottom: 4),
                      child: GestureDetector(
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: sheetCtx,
                            initialTime: settings.dailyReminderTime!,
                          );
                          if (picked != null) {
                            unawaited(HapticFeedback.selectionClick());
                            await settings.setDailyReminder(true, picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: settings.theme.primary.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: settings.theme.primary.withValues(
                                alpha: 0.25,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 15,
                                color: settings.theme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                settings.dailyReminderTime!.format(sheetCtx),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: settings.theme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.tapToChange,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: settings.theme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  FutureBuilder<bool>(
                    future: GroveBiometrics.instance.isAvailable,
                    builder: (_, snap) {
                      final available = snap.data ?? false;
                      if (!available) return const SizedBox.shrink();
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.biometricUnlock,
                          style: TextStyle(
                            color: settings.theme.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          l10n.biometricUnlockSubtitle,
                          style: TextStyle(
                            color: settings.theme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        activeThumbColor: settings.theme.primary,
                        value: settings.biometricUnlock,
                        onChanged: (val) async {
                          unawaited(HapticFeedback.selectionClick());
                          await settings.setBiometricUnlock(val);
                        },
                      );
                    },
                  ),

                  const Divider(height: 32),

                  Text(
                    l10n.languageSection,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: settings.theme.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: settings.theme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.language_rounded,
                        color: settings.theme.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      l10n.languageLabel,
                      style: TextStyle(
                        color: settings.theme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      _localeName(settings.locale),
                      style: TextStyle(
                        color: settings.theme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: settings.theme.textMuted,
                    ),
                    onTap: () => _showLanguagePicker(sheetCtx, settings, l10n),
                  ),

                  const Divider(height: 32),

                  Text(
                    l10n.dataManagement,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: settings.theme.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _showExportSheet(ctx, model, settings),
                    icon: const Icon(Icons.upload_outlined, size: 16),
                    label: Text(l10n.exportGroveBackup),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: settings.theme.textPrimary,
                      side: BorderSide(
                        color: settings.theme.textMuted.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _showImportSheet(ctx, model, settings),
                    icon: const Icon(Icons.download_outlined, size: 16),
                    label: Text(l10n.restoreGroveBackup),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: settings.theme.textPrimary,
                      side: BorderSide(
                        color: settings.theme.textMuted.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.exportImportNote,
                    style: TextStyle(
                      fontSize: 10,
                      color: settings.theme.textMuted,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static const _languageOptions = <String, Locale?>{
    '🌐  System Default': null,
    '🇬🇧  English': Locale('en'),
    '🇸🇦  العربية': Locale('ar'),
    '🇩🇪  Deutsch': Locale('de'),
    '🇪🇸  Español': Locale('es'),
    '🇫🇷  Français': Locale('fr'),
    '🇮🇳  हिंदी': Locale('hi'),
    '🇮🇹  italiano': Locale('it'),
    '🇯🇵  日本語': Locale('ja'),
    '🇰🇷  한국인': Locale('ko'),
    '🇵🇹  português': Locale('pt'),
    '🇵🇰  اردو': Locale('ur'),
    '🇻🇳  tiếng Việt': Locale('vi'),
    '🇨🇳  简体中文': Locale('zh'),
    '🇹🇼  繁體中文': Locale('zh', 'TW'),
  };

  String _localeName(Locale? locale) {
    if (locale == null) return 'System Default';
    for (final entry in _languageOptions.entries) {
      if (entry.value == locale) {
        return entry.key.replaceAll(RegExp(r'^.{2,3}\s+'), '');
      }
    }
    return locale.toLanguageTag();
  }

  Future<void> _showAccentPicker(
    BuildContext ctx,
    GroveSettings settings,
  ) async {
    final result = await showAccentPickerSheet(ctx, settings);
    if (result == null) return;
    unawaited(settings.setCustomAccent(result.color));
  }

  void _showLanguagePicker(
    BuildContext ctx,
    GroveSettings settings,
    AppLocalizations l10n,
  ) {
    final theme = settings.theme;
    showGroveDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        scrollable: true,
        backgroundColor: theme.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          l10n.languageLabel,
          style: TextStyle(
            color: theme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _languageOptions.entries.map((entry) {
            final isSelected = settings.locale == entry.value;
            return ListTile(
              title: Text(
                entry.key,
                style: TextStyle(
                  color: isSelected ? theme.primary : theme.textPrimary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
              trailing: isSelected
                  ? Icon(Icons.check_rounded, color: theme.primary, size: 18)
                  : null,
              onTap: () async {
                unawaited(HapticFeedback.selectionClick());
                await settings.setLocale(entry.value);
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _showExportSheet(
    BuildContext ctx,
    GroveModel model,
    GroveSettings settings,
  ) async {
    final json = model.exportJson();
    final theme = settings.theme;
    final l10n = AppLocalizations.of(ctx);
    final fileName =
        'Grove_backup_${DateFormat("yyyy-MM-dd_HH-mm-ss").format(DateTime.now())}.json';
    final bytes = Uint8List.fromList(utf8.encode(json));
    final messenger = ScaffoldMessenger.of(ctx);

    final Uri? outputUri = await FilePicker.saveFile(
      dialogTitle: l10n.saveGroveBackupDialog,
      fileName: fileName,
      bytes: bytes,
      darwinOptions: const DarwinOptions(saveExtensions: ['json']),
      windowsOptions: const WindowsOptions(saveExtensions: ['json']),
      linuxOptions: const LinuxOptions(saveExtensions: ['json']),
    );

    if (outputUri != null) {
      if (!kIsWeb && !Platform.isAndroid && !Platform.isIOS) {
        try {
          await File.fromUri(outputUri).writeAsString(json);
        } catch (e) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(l10n.saveFailed(e.toString())),
              backgroundColor: GroveTheme.clayRed,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }
      unawaited(HapticFeedback.lightImpact());
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.backupSaved),
          backgroundColor: theme.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showImportSheet(
    BuildContext ctx,
    GroveModel model,
    GroveSettings settings,
  ) async {
    final theme = settings.theme;
    final l10n = AppLocalizations.of(ctx);
    final messenger = ScaffoldMessenger.of(ctx);

    final files = await FilePicker.pickFiles(
      dialogTitle: l10n.selectGroveBackupDialog,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (files.isEmpty) return;

    final filePath = files.first.path;

    String raw;
    try {
      if (!kIsWeb && filePath != null) {
        final fileBytes = await File(filePath).readAsBytes();
        raw = utf8.decode(fileBytes, allowMalformed: true);
      } else {
        final fileBytes = await files.first.xFile.readAsBytes();
        raw = utf8.decode(fileBytes, allowMalformed: true);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.couldNotReadFile),
          backgroundColor: GroveTheme.clayRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (raw.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.couldNotReadFile),
          backgroundColor: GroveTheme.clayRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (model.habits.isNotEmpty) {
      if (!ctx.mounted) return;
      final confirmed = await showDialog<bool>(
        context: ctx,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            l10n.restoreGroveBackup,
            style: TextStyle(color: theme.textPrimary),
          ),
          content: Text(
            l10n.exportImportNote,
            style: TextStyle(color: theme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                l10n.cancel,
                style: TextStyle(color: theme.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: GroveTheme.clayRed,
              ),
              child: Text(l10n.restoreGroveBackup),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    final success = await model.importFromJson(raw);

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? l10n.groveRestored(model.habits.length)
              : l10n.invalidBackup,
        ),
        backgroundColor: success ? theme.primary : GroveTheme.clayRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _emptyState(GroveTheme theme, AppLocalizations l10n) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: CustomPaint(
            painter: FractalTreePainter(
              stage: GrowthStage.sprout,
              baseColor: theme.textMuted,
              progress: 0.6,
              windPhase: 0,
              geneticSeed: 0,
              daysElapsed: 4,
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          l10n.groveIsBare,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w300,
            color: theme.textMuted,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.plantFirstTree,
          style: TextStyle(fontSize: 13, color: theme.textMuted),
        ),
        const SizedBox(height: 120),
      ],
    ),
  );

  Widget _fade(GroveTheme theme, {required bool top}) => Positioned(
    top: top ? 0 : null,
    bottom: top ? null : 0,
    left: 0,
    right: 0,
    height: 130,
    child: IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [theme.bg, theme.bg.withValues(alpha: 0)],
          ),
        ),
      ),
    ),
  );

  Widget _fab(BuildContext context, GroveTheme theme, AppLocalizations l10n) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: PressScale(
          scale: 0.95,
          child: FloatingActionButton.extended(
            onPressed: () => showModalBottomSheet(
              sheetAnimationStyle: Motion.sheet,
              context: context,
              isScrollControlled: true,
              backgroundColor: theme.surfaceHigh,
              useSafeArea: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              builder: (_) => const AddHabitSheet(),
            ),
            backgroundColor: theme.primary,
            foregroundColor: theme.brightness == Brightness.light
                ? Colors.white
                : GroveTheme.dewWhite,
            icon: const Icon(Icons.forest_rounded),
            label: Text(
              l10n.plantATree,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      );
}

class _AboutLinkTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String sublabel;
  final String url;
  final GroveTheme theme;

  const _AboutLinkTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.sublabel,
    required this.url,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.textMuted.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.textPrimary,
                    ),
                  ),
                  Text(
                    sublabel,
                    style: TextStyle(fontSize: 11, color: theme.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.open_in_new_rounded, size: 16, color: theme.textMuted),
          ],
        ),
      ),
    ),
  );
}

class _LayoutButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final GroveTheme theme;

  const _LayoutButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: PressScale(
      scale: 0.95,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: Motion.base,
            curve: Motion.standard,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? theme.primary : theme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? theme.primary
                    : theme.textMuted.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isSelected ? Colors.white : theme.textSecondary,
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : theme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
