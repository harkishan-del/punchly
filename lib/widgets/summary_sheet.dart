import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../theme/daylight.dart';
import '../utils/report.dart';
import '../utils/time_format.dart';
import '../data/backup_service.dart';
import 'controls.dart';

/// Only aggregate information is painted into the export boundary.
class SummarySheet extends StatefulWidget {
  const SummarySheet(this.report, {super.key});
  final Report report;
  @override
  State<SummarySheet> createState() => _SummarySheetState();
}

class _SummarySheetState extends State<SummarySheet> {
  final capture = GlobalKey();
  bool busy = false;
  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary = capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw const FileSystemException();
      final bytes = data.buffer.asUint8List();
      final temp = await getTemporaryDirectory();
      final period = widget.report.week ? 'week' : 'month';
      final name = 'Punchly-$period-${dayKey(widget.report.start)}-${DateTime.now().millisecondsSinceEpoch}.png';
      final file = await File('${temp.path}/$name').writeAsBytes(bytes, flush: true);
      await initAutoBackup();
      final saved = await MediaStore().saveFile(
        tempFilePath: file.path,
        dirType: DirType.download,
        dirName: DirName.download,
      );
      if (saved == null) throw const FileSystemException();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Saved to Download/Punchly'),
          duration: const Duration(seconds: 3),
          persist: false,
          action: SnackBarAction(
            label: 'Share',
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  files: [XFile.fromData(bytes, mimeType: 'image/png')],
                  fileNameOverrides: [name],
                ),
              );
            },
          ),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => error = 'Couldn’t save this image. Check available storage.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? error;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sheetHeader(context, 'Share summary'),
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 1,
          child: FittedBox(
            child: RepaintBoundary(key: capture, child: SummaryArt(widget.report)),
          ),
        ),
      ),
      gap,
      copy('Save an image with totals only. Individual punch times stay private.'),
      if (error != null) ...[gap, warning(error!)],
      roomy,
      action(busy ? 'Saving…' : 'Save image', busy ? null : save, icon: 'download'),
    ],
  );
}

class SummaryArt extends StatelessWidget {
  final Report report;
  const SummaryArt(this.report, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget label(
      double x,
      double baseline,
      double size,
      String text, {
      double spacing = -1,
      int weight = 700,
      Color color = ink,
    }) => Positioned(
      left: x,
      top: baseline - size,
      width: 1000 - x,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Baseline(
            baseline: size,
            baselineType: TextBaseline.alphabetic,
            child: Text(
              text,
              textScaler: TextScaler.noScaling,
              style: type(size, spacing: spacing, weight: weight, height: 1, color: color),
            ),
          ),
        ),
      ),
    );
    return SizedBox.square(
      dimension: 1080,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffd5edff), Color(0xfffff9e7), Color(0xffffefcd)],
            stops: [0, .7, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(left: 82, top: 82, child: SvgPicture.asset('assets/art/sun.svg', width: 71)),
            label(173, 142, 67, 'Punchly', spacing: -4, weight: 800, color: const Color(0xff344e69)),
            label(88, 298, 55, report.title),
            label(85, 474, 154, hm(report.work), spacing: -5, weight: 730),
            label(90, 545, 43, 'Hours worked', weight: 500, color: const Color(0xff516d84)),
            label(89, 690, 43, '${report.count} workdays   ·   ${hm(report.breaks)} on break'),
            Positioned(
              left: 860,
              top: 186,
              child: SvgPicture.asset('assets/art/share-balloon.svg', width: 120, height: 162),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              child: SvgPicture.asset('assets/art/vista.svg', width: 1080, height: 313, fit: BoxFit.fill),
            ),
          ],
        ),
      ),
    );
  }
}
