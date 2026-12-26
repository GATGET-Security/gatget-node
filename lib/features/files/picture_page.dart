import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';

Future<void> openPicture(BuildContext context, FileHost host, RemoteFile file, {required FilesAt at}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => PicturePage(host: host, file: file, at: at),
      ),
    );

/// Shows a picture without leaving a copy on the phone.
///
/// The file comes from outside, so its size is limited before it is read,
/// and that of the picture before it is unpacked: a few bytes can stand for
/// thousands of millions of pixels.
class PicturePage extends ConsumerStatefulWidget {
  const PicturePage({super.key, required this.host, required this.file, required this.at});
  final FileHost host;
  final RemoteFile file;
  final FilesAt at;

  static const maxBytes = 32 * 1024 * 1024;
  static const maxPixels = 40 * 1000 * 1000;
  static const _side = 2560;

  /// `null` if it is no picture, or too large to unpack.
  static Future<ui.Image?> decode(Uint8List bytes) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final (w, h) = (descriptor.width, descriptor.height);
      if (w <= 0 || h <= 0 || w * h > maxPixels) return null;
      final scale = math.min(1, _side / math.max(w, h));
      codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (w * scale).round()),
        targetHeight: math.max(1, (h * scale).round()),
      );
      return (await codec.getNextFrame()).image;
    } on Object {
      return null;
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  @override
  ConsumerState<PicturePage> createState() => _PicturePageState();
}

class _PicturePageState extends ConsumerState<PicturePage> {
  final _cancel = CancelToken();
  ui.Image? _image;
  Object? _error;
  String? _message;
  double? _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _cancel.cancel();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final l = context.l10n;
    setState(() {
      _error = _message = null;
      _progress = null;
    });
    try {
      final bytes = await ref.read(fileBrowserProvider(widget.at).notifier).run((ops) async {
        final file = await ops.fs.stat(await ops.fs.resolve(widget.file.path));
        if (file.size > PicturePage.maxBytes) return null;
        final out = BytesBuilder(copy: false);
        await for (final chunk in ops.fs.read(file.path)) {
          _cancel.check();
          out.add(chunk);
          if (out.length > PicturePage.maxBytes) return null;
          if (mounted && file.size > 0) setState(() => _progress = math.min(1, out.length / file.size));
        }
        return out.takeBytes();
      });
      if (!mounted) return;
      if (bytes == null) {
        return setState(() => _message = l.fmPictureTooLarge(context.fmt.bytes(PicturePage.maxBytes)));
      }
      final image = await PicturePage.decode(bytes);
      if (!mounted) return image?.dispose();
      setState(() => image == null ? _message = l.fmPictureFailed : _image = image);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the connection while the page is open.
    ref.watch(fileBrowserProvider(widget.at).select((s) => s.path));
    final name = shown(widget.file.name);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              '${widget.host.displayName} · ${context.fmt.bytes(widget.file.size)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: _error != null
              ? SingleChildScrollView(
                  child: ErrorPanel(error: _error!, onRetry: () => unawaited(_load())),
                )
              : _message != null
              ? EmptyHint(icon: LucideIcons.imageOff, text: _message!)
              : _image == null
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: LinearProgressIndicator(value: _progress),
                )
              : InteractiveViewer(
                  maxScale: 8,
                  child: Semantics(
                    image: true,
                    label: name,
                    child: SizedBox.expand(
                      child: RawImage(image: _image, fit: BoxFit.contain),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
