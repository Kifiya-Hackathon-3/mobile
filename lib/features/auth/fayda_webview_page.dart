import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../theme/brand_spacing.dart';
import 'viewmodel/fayda_kyc_viewmodel.dart';

/// Opens the Fayda authorization URL in a WebView.
/// Starts polling once the page loads and calls [onCompleted] when done.
class FaydaWebViewPage extends StatefulWidget {
  const FaydaWebViewPage({
    super.key,
    required this.authorizationUrl,
    required this.viewModel,
    required this.onCompleted,
    required this.onFailed,
  });

  final String authorizationUrl;
  final FaydaKycViewModel viewModel;
  final VoidCallback onCompleted;
  final VoidCallback onFailed;

  @override
  State<FaydaWebViewPage> createState() => _FaydaWebViewPageState();
}

class _FaydaWebViewPageState extends State<FaydaWebViewPage> {
  late final WebViewController _controller;
  bool _pageLoaded = false;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!_pageLoaded) {
              _pageLoaded = true;
              widget.viewModel.startPolling();
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.authorizationUrl));

    widget.viewModel.addListener(_onVmChanged);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onVmChanged);
    super.dispose();
  }

  void _onVmChanged() {
    if (!mounted) return;
    if (widget.viewModel.status == FaydaKycStatus.completed) {
      widget.onCompleted();
    } else if (widget.viewModel.status == FaydaKycStatus.failed) {
      widget.onFailed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Verify with Fayda',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Cancel',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, child) {
              final polling =
                  widget.viewModel.status == FaydaKycStatus.polling ||
                      widget.viewModel.status == FaydaKycStatus.waitingForAuth;
              return polling
                  ? LinearProgressIndicator(
                      minHeight: 2,
                      backgroundColor: Colors.transparent,
                      color: scheme.secondary,
                    )
                  : const SizedBox(height: 2);
            },
          ),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, child) {
              if (widget.viewModel.status == FaydaKycStatus.completed) {
                return _OverlayMessage(
                  icon: Icons.check_circle_rounded,
                  color: scheme.primary,
                  message: 'Identity verified successfully!',
                );
              }
              if (widget.viewModel.status == FaydaKycStatus.failed) {
                return _OverlayMessage(
                  icon: Icons.error_outline_rounded,
                  color: scheme.error,
                  message:
                      widget.viewModel.errorMessage ?? 'Verification failed.',
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(BrandSpacing.md),
          child: ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, child) {
              final status = widget.viewModel.status;
              String label;
              if (status == FaydaKycStatus.polling ||
                  status == FaydaKycStatus.waitingForAuth) {
                label = 'Waiting for verification…';
              } else {
                label = 'Checking status…';
              }
              return Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OverlayMessage extends StatelessWidget {
  const _OverlayMessage({
    required this.icon,
    required this.color,
    required this.message,
  });
  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: color),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
