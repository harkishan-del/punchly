import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/backup_service.dart';
import '../data/punch_store.dart';
import '../theme/daylight.dart';
import '../utils/report.dart';
import '../widgets/controls.dart';
import '../widgets/goal_sheet.dart';
import '../widgets/math_captcha_dialog.dart';

class SettingsScreen extends StatefulWidget {
  final PunchStore store;
  const SettingsScreen({super.key, required this.store});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  PunchStore get store => widget.store;
  bool busy = false;
  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await task();
    } catch (_) {
      if (mounted) tell(context, 'Couldn’t complete that action. Check available storage.', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> guard(bool clear) async {
    if (clear && store.events.isEmpty) {
      tell(context, 'There is nothing to clear');
      return;
    }
    final ok = await showMathCaptchaDialog(
      context,
      title: clear ? 'Clear all data?' : 'Delete backup?',
      description: clear
          ? 'Remove all ${store.events.length} time stamps from this device. Your backup stays separate. This cannot be undone.'
          : 'Remove the automatic backup in Download/Punchly. Your time stamps stay in place. This cannot be undone.',
      confirmLabel: clear ? 'Clear all' : 'Delete',
    );
    if (!mounted || !ok) return;
    if (clear) {
      await store.clearAll();
      if (mounted) tell(context, 'All stamps cleared');
    } else {
      await initAutoBackup();
      final deleted = await deleteAutoBackup();
      if (mounted) tell(context, deleted ? 'Backup deleted' : 'No backup file was found');
    }
  }

  Future<void> goal([int? step]) async {
    final value = step == null
        ? await panel<double>(context, GoalSheet(store.targetHours))
        : nextGoal(store.targetHours, step);
    if (value == null || !mounted) return;
    HapticFeedback.selectionClick();
    await store.setTargetHours(value);
  }

  Future<void> export() async {
    if (store.events.isEmpty) {
      tell(context, 'There is nothing to export yet');
      return;
    }
    final json = buildBackupJson(store.events, store.targetHours);
    final folder = await getTemporaryDirectory();
    final name = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File('${folder.path}/punchly-backup-$name.json');
    await file.writeAsString(json);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Punchly backup'));
  }

  Future<void> restore(BackupData data) async {
    if (data.events.isEmpty) throw InvalidBackupException('That file has no stamps to import.');
    if (!mounted) return;
    final ok = await panel<bool>(
      context,
      Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            chipIcon('history', Tone.blue, size: 53),
            gap,
            Text('Restore backup?', style: heading(25)),
            const SizedBox(height: 11),
            copy(
              'This will replace ${store.events.length} current stamps with ${data.events.length} stamps from the backup. This cannot be undone.',
            ),
            roomy,
            pair(
              action('Cancel', () => Navigator.pop(ctx), tone: Tone.plain, compact: true),
              action('Restore', () => Navigator.pop(ctx, true), tone: Tone.blue, compact: true),
            ),
          ],
        ),
      ),
      dialog: true,
    );
    if (ok != true || !mounted) return;
    await store.importEvents(data.events, targetHours: data.targetHours);
    if (mounted) tell(context, '${data.events.length} stamps restored');
  }

  Future<void> import() async {
    bool retry;
    do {
      retry = false;
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (!mounted || picked == null) return;
      try {
        final raw = utf8.decode(await picked.readAsBytes());
        final data = parseBackupJson(raw);
        await restore(data);
      } on InvalidBackupException catch (err) {
        retry = await invalid(err.message);
      } on FormatException {
        retry = await invalid('This file isn’t valid JSON.');
      } on FileSystemException {
        retry = await invalid('This file couldn’t be read.');
      }
    } while (retry && mounted);
  }

  Future<bool> invalid(String message) async {
    if (!mounted) return false;
    return await panel<bool>(
          context,
          Builder(
            builder: (ctx) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chipIcon('circle-alert', Tone.rose, size: 53),
                gap,
                Text('Couldn’t import', style: heading(25)),
                const SizedBox(height: 11),
                copy('$message Your stamps are unchanged.'),
                roomy,
                pair(
                  action('Cancel', () => Navigator.pop(ctx), tone: Tone.plain, compact: true),
                  action('Try again', () => Navigator.pop(ctx, true), tone: Tone.blue, compact: true),
                ),
              ],
            ),
          ),
          dialog: true,
        ) ??
        false;
  }

  Future<void> backup() async {
    BackupData? available;
    String status = 'No saved copy';
    try {
      available = await readAutoBackup();
      if (available != null) {
        status = '${available.events.length} stamps';
        if (available.targetHours != null) status += ' · ${goalTime(available.targetHours!)} goal';
      }
    } catch (_) {
      status = 'Couldn’t read the saved copy';
    }
    if (!mounted) return;
    final choice = await panel<String>(
      context,
      Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheetHeader(ctx, 'Automatic backup'),
            copy(
              'Punchly updates Download/Punchly/punchly-backup.json when the app starts with saved stamps. Back up now to replace the saved copy with your latest entries.',
            ),
            gap,
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(color: const Color(0xffedfaf5), borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  glyph('file-json-2', 26, Tone.mint.foreground),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(status, style: type(16, weight: 700, color: Tone.mint.foreground)),
                  ),
                ],
              ),
            ),
            gap,
            if (available?.events.isNotEmpty == true)
              action('Restore this backup', () => Navigator.pop(ctx, 'restore'), tone: Tone.blue),
            const SizedBox(height: 12),
            linkButton('Back up now', store.events.isEmpty ? null : () => Navigator.pop(ctx, 'save')),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'save') {
      await initAutoBackup();
      await writeAutoBackup(store.events, store.targetHours);
      if (mounted) tell(context, 'Backup saved in Download/Punchly');
    } else if (choice == 'restore' && available != null) {
      await restore(available);
    }
  }

  void privacy() => panel<void>(
    context,
    Builder(
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sheetHeader(ctx, 'Your data'),
          for (final section in {
            'On this device':
                'Your time stamps and daily goal are stored locally in Punchly. No account is required.',
            'Automatic backup':
                'Download/Punchly holds a separate JSON file that can remain after you uninstall. Clearing stamps does not delete that copy.',
            'When you share':
                'JSON exports include exact times. Summary images contain totals only. You choose who receives these files.',
          }.entries) ...[
            Text(section.key, style: type(16, weight: 700)),
            const SizedBox(height: 5),
            copy(section.value),
            gap,
          ],
          action('Got it', () => Navigator.pop(ctx), tone: Tone.blue),
        ],
      ),
    ),
  );

  Widget row(String icon, String name, String note, Tone tone, VoidCallback tap) => Press(
    onTap: tap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 79),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Row(
        children: [
          chipIcon(icon, tone),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: type(16, weight: 680)),
                const SizedBox(height: 3),
                Text(note, style: type(13, color: hint)),
              ],
            ),
          ),
          glyph('chevron-right', 17, const Color(0xff98aab9)),
        ],
      ),
    ),
  );
  Widget group(List<Widget> items) => Container(
    decoration: BoxDecoration(
      color: white,
      borderRadius: BorderRadius.circular(23),
      boxShadow: const [BoxShadow(color: Color(0x0659819e), blurRadius: 15, offset: Offset(0, 3))],
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[if (i != 0) const Divider(height: 1, color: line), items[i]],
      ],
    ),
  );
  Widget label(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(7, 23, 7, 9),
    child: Text(text, style: type(14, color: muted, weight: 660)),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffe5f4ff), Color(0xfff4f8fc)],
          stops: [0, .4],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: store,
              builder: (context, child) => AbsorbPointer(
                absorbing: busy,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(23, 10, 21, 10),
                      child: Row(
                        children: [
                          round('arrow-left', 'Back', () => Navigator.pop(context)),
                          const SizedBox(width: 14),
                          Text('Settings', style: heading(28)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(19, 13, 19, 22),
                        children: [
                          group([
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 74),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Press(
                                      onTap: () => run(() => goal()),
                                      child: Row(
                                        children: [
                                          chipIcon('goal', Tone.peach),
                                          const SizedBox(width: 12),
                                          Flexible(child: Text('Daily goal', style: type(16, weight: 680))),
                                        ],
                                      ),
                                    ),
                                  ),
                                  round(
                                    'minus',
                                    'Decrease goal',
                                    store.targetHours <= 1 ? null : () => run(() => goal(-1)),
                                    size: 34,
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(minWidth: 50),
                                      child: Text(
                                        goalTime(store.targetHours),
                                        textAlign: TextAlign.center,
                                        style: type(16, weight: 700, spacing: -.64),
                                      ),
                                    ),
                                  ),
                                  round(
                                    'plus',
                                    'Increase goal',
                                    store.targetHours >= 16 ? null : () => run(() => goal(1)),
                                    size: 34,
                                  ),
                                ],
                              ),
                            ),
                          ]),
                          label('Your data'),
                          group([
                            row('history', 'Automatic backup', 'Download/Punchly', Tone.mint, () => run(backup)),
                            row(
                              'file-down',
                              'Export data',
                              'Share a Punchly JSON file',
                              Tone.blue,
                              () => run(export),
                            ),
                            row(
                              'file-up',
                              'Import data',
                              'Restore from a JSON backup',
                              Tone.lilac,
                              () => run(import),
                            ),
                          ]),
                          label('Privacy & storage'),
                          group([
                            row(
                              'shield-check',
                              'How data is handled',
                              'Storage, files, and sharing',
                              Tone.mint,
                              privacy,
                            ),
                            row(
                              'folder-x',
                              'Delete backup',
                              'Keep the current time stamps',
                              Tone.rose,
                              () => run(() => guard(false)),
                            ),
                            row(
                              'trash-2',
                              'Clear all data',
                              'Remove every time stamp',
                              Tone.rose,
                              () => run(() => guard(true)),
                            ),
                          ]),
                          roomy,
                          Text(
                            'Your stamps are stored on this device.\nNo account required.',
                            textAlign: TextAlign.center,
                            style: type(13, color: hint, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
