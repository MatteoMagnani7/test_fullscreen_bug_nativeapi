import 'package:flutter/material.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

void main() {
  runApp(const FullscreenBugReproApp());
}

class FullscreenBugReproApp extends StatelessWidget {
  const FullscreenBugReproApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'nativeapi fullscreen repro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const ReproHomePage(),
    );
  }
}

class ReproHomePage extends StatefulWidget {
  const ReproHomePage({super.key});

  @override
  State<ReproHomePage> createState() => _ReproHomePageState();
}

class _ReproHomePageState extends State<ReproHomePage> {
  Window? _window;
  bool _wantFullScreen = false;
  // Suspected bug path: defer isFullScreen + OverlayEntry to a post-frame callback.
  bool _scheduleFullScreenApply = false;
  OverlayEntry? _fullscreenOverlay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _readyWindow());
  }

  @override
  void dispose() {
    _fullscreenOverlay?.remove();
    _fullscreenOverlay = null;
    super.dispose();
  }

  void _readyWindow() {
    final window = WindowManager.instance.getCurrent();
    if (window == null) return;
    window.titleBarStyle = TitleBarStyle.hidden;
    window.minimumSize = const Size(640, 480).toNative();
    window.center();
    setState(() => _window = window);
  }

  void _applyReproFullScreen() {
    final window = _window;
    if (window == null || !mounted) return;

    if (_wantFullScreen) {
      window.isFullScreen = true;
      _fullscreenOverlay?.remove();
      _fullscreenOverlay = OverlayEntry(
        builder: (context) => Material(
          color: const Color(0xFF1B5E20),
          child: SafeArea(
            child: Center(
              child: FilledButton(
                onPressed: () {
                  setState(() {
                    _wantFullScreen = false;
                    _scheduleFullScreenApply = true;
                  });
                },
                child: const Text('Exit'),
              ),
            ),
          ),
        ),
      );
      Overlay.of(context, rootOverlay: true).insert(_fullscreenOverlay!);
    } else {
      _fullscreenOverlay?.remove();
      _fullscreenOverlay = null;
      window.isFullScreen = false;
    }
    setState(() {});
  }

  void _toggleMaximize() {
    final window = _window;
    if (window == null) return;
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
    setState(() {});
  }

  void _toggleDirectFullScreen() {
    final window = _window;
    if (window == null) return;
    window.isFullScreen = !window.isFullScreen;
    setState(() {});
  }

  String get _modeLabel {
    final window = _window;
    if (window == null) return 'starting…';
    if (window.isFullScreen) return 'fullscreen';
    if (window.isMaximized) return 'maximized';
    return 'windowed';
  }

  String get _sizeLabel {
    final window = _window;
    if (window == null) return '—';
    final size = window.size.toSize();
    return '${size.width.round()} × ${size.height.round()}';
  }

  @override
  Widget build(BuildContext context) {
    if (_scheduleFullScreenApply) {
      _scheduleFullScreenApply = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyReproFullScreen());
    }

    final window = _window;
    final isMaximized = window?.isMaximized ?? false;

    return Scaffold(
      body: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: SizedBox(
              height: 40,
              child: Row(
                children: [
                  Expanded(
                    child: DragToMoveArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'nativeapi fullscreen repro',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: window == null ? null : () => window.minimize(),
                    child: const Text('Minimize'),
                  ),
                  TextButton(
                    onPressed: window == null ? null : _toggleMaximize,
                    child: Text(isMaximized ? 'Restore' : 'Maximize'),
                  ),
                  TextButton(
                    onPressed: window == null ? null : () => window.close(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: const Color(0xFF0D47A1),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _modeLabel,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'window size: $_sizeLabel',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Flutter view: '
                        '${MediaQuery.sizeOf(context).width.round()} × '
                        '${MediaQuery.sizeOf(context).height.round()}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: window == null
                              ? null
                              : () {
                                  setState(() {
                                    _wantFullScreen = !_wantFullScreen;
                                    _scheduleFullScreenApply = true;
                                  });
                                },
                          child: Text(
                            _wantFullScreen
                                ? 'Toggle OS Fullscreen (post-frame + overlay) — exit'
                                : 'Toggle OS Fullscreen (post-frame + overlay)',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed:
                              window == null ? null : _toggleDirectFullScreen,
                          child: const Text(
                            'Toggle OS Fullscreen (naive / direct)',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: window == null ? null : _toggleMaximize,
                          child: Text(
                            isMaximized ? 'Unmaximize' : 'Toggle Maximize',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
