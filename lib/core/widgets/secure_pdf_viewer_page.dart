import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdfrx/pdfrx.dart';

typedef PdfDocumentWidgetBuilder = Widget Function(
  BuildContext context,
  Uint8List bytes,
  String sourceName,
);

class PdfViewerArgs {
  const PdfViewerArgs({
    required this.title,
    required this.endpointPath,
    this.subtitle,
    this.preloadedBytes,
    this.pdfContentBuilder,
  });

  final String title;
  final String endpointPath;
  final String? subtitle;
  final Uint8List? preloadedBytes;
  final PdfDocumentWidgetBuilder? pdfContentBuilder;
}

/// Authenticated PDF viewer fetching `application/pdf` bytes via Bearer [ApiClient]
/// and verifying `%PDF-` magic header before rendering.
class SecurePdfViewerPage extends StatefulWidget {
  const SecurePdfViewerPage({
    super.key,
    required this.args,
  });

  final PdfViewerArgs args;

  @override
  State<SecurePdfViewerPage> createState() => _SecurePdfViewerPageState();
}

class _SecurePdfViewerPageState extends State<SecurePdfViewerPage> {
  final PdfViewerController _controller = PdfViewerController();

  Uint8List? _bytes;
  bool _loading = true;
  String? _error;
  int _currentPage = 1;
  int? _pageCount;

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  @override
  void didUpdateWidget(covariant SecurePdfViewerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.args.endpointPath != widget.args.endpointPath ||
        oldWidget.args.preloadedBytes != widget.args.preloadedBytes) {
      _loadDocument();
    }
  }

  Future<void> _loadDocument() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final preloaded = widget.args.preloadedBytes;
      if (preloaded == null && !_isAllowedPdfEndpoint(widget.args.endpointPath)) {
        throw const AppException(
          code: 'INVALID_PDF_ENDPOINT',
          message: 'This document could not be opened.',
        );
      }

      final bytes = preloaded ??
          await context.read<ApiClient>().getBytes(widget.args.endpointPath);

      if (bytes.length < 5 ||
          ascii.decode(bytes.sublist(0, 5), allowInvalid: true) != '%PDF-') {
        throw const AppException(
          code: 'INVALID_PDF_PAYLOAD',
          message: 'Downloaded document is not a valid PDF file.',
        );
      }

      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _loading = false;
      });
    } on AppException catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load protected PDF document.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CareSyncScaffold(
      title: widget.args.title,
      actions: <Widget>[
        if (_pageCount != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: Center(
              child: AppStatusBadge(
                label: 'Page $_currentPage / $_pageCount',
                tone: StatusBadgeTone.forest,
              ),
            ),
          ),
        IconButton(
          tooltip: 'Reload document',
          onPressed: _loadDocument,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(color: AppColors.deepMineral),
            SizedBox(height: 12),
            Text('Downloading secured clinical PDF…'),
          ],
        ),
      );
    }

    if (_error != null || _bytes == null) {
      return Center(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: ErrorStateView(
            title: 'PDF access failed',
            message: _error ?? 'No document bytes available.',
            onRetry: _loadDocument,
          ),
        ),
      );
    }

    final customBuilder = widget.args.pdfContentBuilder;
    if (customBuilder != null) {
      return customBuilder(context, _bytes!, widget.args.endpointPath);
    }

    return PdfViewer.data(
      _bytes!,
      sourceName: widget.args.endpointPath,
      controller: _controller,
      params: PdfViewerParams(
        backgroundColor: AppColors.warmIvory,
        onDocumentChanged: (document) {
          if (mounted && document != null) {
            setState(() => _pageCount = document.pages.length);
          }
        },
        onPageChanged: (pageNumber) {
          if (mounted && pageNumber != null) {
            setState(() => _currentPage = pageNumber);
          }
        },
      ),
    );
  }

  static bool _isAllowedPdfEndpoint(String path) {
    final trimmed = path.trim();
    if (trimmed.contains('..') || trimmed.contains('://')) return false;
    return trimmed.startsWith('/pathology/reports/') ||
        trimmed.startsWith('/pharmacy/orders/');
  }
}
