import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../theme/brand_spacing.dart';
import 'viewmodel/liveness_viewmodel.dart';

const _livenessHost = '185.222.240.66';
const _apiBase = 'https://185.222.240.66';
const _appScheme = 'myapp';
const _androidPackage = 'com.example.my_app';

String buildLivenessUrl(String correlationId) {
  final params = {
    'embedded': 'true',
    'autostart': 'true',
    'api_base': _apiBase,
    'app_scheme': _appScheme,
    'android_package': _androidPackage,
    'state': correlationId,
    'success_redirect': '$_appScheme://liveness/success',
    'fail_redirect': '$_appScheme://liveness/fail',
  };
  final query = params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');
  return 'https://$_livenessHost/?$query';
}

class LivenessWebViewPage extends StatefulWidget {
  const LivenessWebViewPage({
    super.key,
    required this.viewModel,
    required this.onPassed,
    required this.onFailed,
  });

  final LivenessViewModel viewModel;
  final VoidCallback onPassed;
  final VoidCallback onFailed;

  @override
  State<LivenessWebViewPage> createState() => _LivenessWebViewPageState();
}

class _LivenessWebViewPageState extends State<LivenessWebViewPage> {
  late final String _correlationId;
  // ignore: unused_field
  InAppWebViewController? _webController;
  StreamSubscription<Uri>? _deepLinkSub;
  bool _handled = false;

  bool _cameraGranted = false;

  @override
  void initState() {
    super.initState();
    _correlationId = const Uuid().v4();
    _setupDeepLinks();
    _requestCameraPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.viewModel.setRunning();
    });
  }

  Future<void> _requestCameraPermission() async {
    // Request camera + microphone together (some liveness SDKs need both).
    // On Android 13+ these are separate runtime permissions.
    final results = await [
      Permission.camera,
      Permission.microphone,
    ].request();

    final camStatus = results[Permission.camera]!;
    final micStatus = results[Permission.microphone]!;
    debugPrint('[LivenessWebView] camera=$camStatus  microphone=$micStatus');

    if (!mounted) return;

    if (camStatus.isPermanentlyDenied || micStatus.isPermanentlyDenied) {
      // User ticked "Don't ask again" — send them to app settings
      _showPermissionSettingsDialog();
      return;
    }

    setState(() => _cameraGranted = camStatus.isGranted);
  }

  void _showPermissionSettingsDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Camera permission required'),
        content: const Text(
          'Camera access was permanently denied. '
          'Please open Settings and allow camera permission for this app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _setupDeepLinks() {
    final appLinks = AppLinks();
    _deepLinkSub = appLinks.uriLinkStream.listen((uri) {
      if (_handled) return;
      if (uri.scheme == _appScheme && uri.host == 'liveness') {
        _handleDeepLink(uri);
      }
    });
  }

  void _handleDeepLink(Uri uri) {
    if (_handled) return;
    _handled = true;
    final result = LivenessResult.fromUri(uri);
    widget.viewModel.handleResult(result);
    if (result.passed) {
      widget.onPassed();
    } else {
      widget.onFailed();
    }
  }

  void _handleJsBridgePayload(Map<String, dynamic> payload) {
    if (_handled) return;
    if (payload['type'] == 'LIVENESS_RESULT') {
      _handled = true;
      final result = LivenessResult.fromPayload(payload);
      widget.viewModel.handleResult(result);
      if (result.passed) {
        widget.onPassed();
      } else {
        widget.onFailed();
      }
    }
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final url = buildLivenessUrl(_correlationId);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Liveness Check',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Cancel',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Stack(
        children: [
          if (_cameraGranted)
          InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(url)),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              mediaPlaybackRequiresUserGesture: false,
              allowsInlineMediaPlayback: true,
              mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
              useHybridComposition: false,
              allowUniversalAccessFromFileURLs: true,
              allowFileAccessFromFileURLs: true,
              overScrollMode: OverScrollMode.NEVER,
              cacheMode: CacheMode.LOAD_DEFAULT,
            ),
            onWebViewCreated: (controller) {
              _webController = controller;
              debugPrint('[LivenessWebView] created, loading: $url');
              controller.addJavaScriptHandler(
                handlerName: 'livenessResult',
                callback: (args) {
                  debugPrint('[LivenessWebView] JS bridge payload: $args');
                  if (args.isNotEmpty && args[0] is Map) {
                    _handleJsBridgePayload(
                        Map<String, dynamic>.from(args[0] as Map));
                  }
                },
              );
            },
            onLoadStart: (controller, url) {
              debugPrint('[LivenessWebView] onLoadStart: $url');
            },
            onLoadStop: (controller, url) async {
              debugPrint('[LivenessWebView] onLoadStop: $url');
              await controller.evaluateJavascript(source: '''
                window.addEventListener('message', function(event) {
                  try {
                    var data = typeof event.data === 'string'
                      ? JSON.parse(event.data) : event.data;
                    if (data && data.type === 'LIVENESS_RESULT') {
                      window.flutter_inappwebview.callHandler('livenessResult', data);
                    }
                  } catch(e) {}
                });
              ''');
            },
            onReceivedError: (controller, request, error) {
              debugPrint('[LivenessWebView] onReceivedError: ${request.url}  code=${error.type}  msg=${error.description}');
            },
            onReceivedHttpError: (controller, request, response) {
              debugPrint('[LivenessWebView] onReceivedHttpError: ${request.url}  status=${response.statusCode}');
            },
            onReceivedServerTrustAuthRequest: (controller, challenge) async {
              // Trust the self-signed cert on the liveness server
              debugPrint('[LivenessWebView] SSL challenge host: ${challenge.protectionSpace.host}');
              return ServerTrustAuthResponse(
                action: ServerTrustAuthResponseAction.PROCEED,
              );
            },
            onPermissionRequest: (controller, request) async {
              debugPrint('[LivenessWebView] permission request: ${request.resources}');
              return PermissionResponse(
                resources: request.resources,
                action: PermissionResponseAction.GRANT,
              );
            },
            shouldOverrideUrlLoading: (controller, navigationAction) async {
              final uri = navigationAction.request.url;
              debugPrint('[LivenessWebView] shouldOverrideUrlLoading: $uri');
              if (uri != null &&
                  uri.scheme == _appScheme &&
                  uri.host == 'liveness') {
                _handleDeepLink(Uri.parse(uri.toString()));
                return NavigationActionPolicy.CANCEL;
              }
              return NavigationActionPolicy.ALLOW;
            },
            onConsoleMessage: (controller, msg) {
              debugPrint('[LivenessWebView:JS] ${msg.messageLevel}: ${msg.message}');
            },
          ),
          if (!_cameraGranted)
            Container(
              color: scheme.surface,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      'Requesting camera permission…',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, child) {
              final status = widget.viewModel.status;
              if (status == LivenessStatus.passed) {
                return _ResultOverlay(
                  icon: Icons.check_circle_rounded,
                  color: scheme.primary,
                  title: 'Liveness passed',
                  subtitle: widget.viewModel.result?.score != null
                      ? 'Score: ${widget.viewModel.result!.score}'
                      : null,
                );
              }
              if (status == LivenessStatus.failed) {
                return _ResultOverlay(
                  icon: Icons.cancel_rounded,
                  color: scheme.error,
                  title: 'Liveness failed',
                  subtitle: widget.viewModel.result?.message,
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(BrandSpacing.sm),
          child: Text(
            'Point your camera at your face and follow the instructions',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;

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
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
