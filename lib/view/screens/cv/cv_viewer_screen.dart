import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../services/cv_service.dart';
import '../../../utils/app_colors.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/loading_view.dart';

/// Shows a CV inside the app. PDFs are drawn here; Word files (older
/// uploads) get a button to open them in another app.
class CvViewerScreen extends StatefulWidget {
  const CvViewerScreen({super.key, required this.cvId, this.title});

  final String cvId;
  final String? title;

  static void open(String cvId, {String? title}) {
    if (cvId.isEmpty) {
      Get.snackbar('No CV', 'There is no CV to show.');
      return;
    }
    Get.to(() => CvViewerScreen(cvId: cvId, title: title));
  }

  @override
  State<CvViewerScreen> createState() => _CvViewerScreenState();
}

class _CvViewerScreenState extends State<CvViewerScreen> {
  late Future<CvFile> _cv = CvService.download(widget.cvId);

  void _retry() => setState(() => _cv = CvService.download(widget.cvId));

  Future<void> _openOutside(CvFile cv) async {
    try {
      await CvService.openExternally(cv);
    } catch (e) {
      Get.snackbar('Could not open', '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CvFile>(
      future: _cv,
      builder: (context, snap) {
        final cv = snap.data;
        final Widget body;
        if (snap.connectionState != ConnectionState.done) {
          body = const Center(child: LoadingView());
        } else if (snap.hasError || cv == null) {
          body = _Message(
            icon: Icons.error_outline_rounded,
            text: '${snap.error ?? 'Could not load the CV.'}',
            button: 'Try again',
            onPressed: _retry,
          );
        } else if (cv.isPdf) {
          body = SfPdfViewer.memory(
            cv.bytes,
            canShowScrollHead: true,
            onDocumentLoadFailed: (details) =>
                Get.snackbar('Could not show the PDF', details.description),
          );
        } else {
          body = _Message(
            icon: Icons.description_outlined,
            text: 'This CV is a Word file. Word files cannot be shown inside '
                'the app.',
            button: 'Open in another app',
            onPressed: () => _openOutside(cv),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(cv?.name ?? widget.title ?? 'CV'),
            actions: [
              if (cv != null)
                IconButton(
                  tooltip: 'Open in another app',
                  onPressed: () => _openOutside(cv),
                  icon: const Icon(Icons.open_in_new_rounded),
                ),
            ],
          ),
          body: body,
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    required this.button,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final String button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Icon(icon, size: 48, color: AppColors.textSecondary),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            CustomButton(text: button, onPressed: onPressed),
          ],
        ),
      ),
    );
  }
}
