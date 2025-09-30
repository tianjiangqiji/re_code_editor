part of re_editor;

class _CodeAiCompletionOverlay extends StatefulWidget {
  final Offset position;
  final String suggestion;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final CodeAiCompletionBuilder? builder;

  const _CodeAiCompletionOverlay({
    required this.position,
    required this.suggestion,
    required this.onAccept,
    required this.onReject,
    this.builder,
  });

  @override
  State<_CodeAiCompletionOverlay> createState() => _CodeAiCompletionOverlayState();
}

class _CodeAiCompletionOverlayState extends State<_CodeAiCompletionOverlay> {
  @override
  Widget build(BuildContext context) {
    // 如果提供了自定义构建器，则使用自定义UI
    if (widget.builder != null) {
      return widget.builder!(
        context,
        widget.position,
        widget.suggestion,
        widget.onAccept,
        widget.onReject,
      );
    }
    
    // 否则使用默认UI
    return GestureDetector(
      onTap: () {
        // 点击弹窗外部区域时关闭弹窗
        widget.onReject();
      },
      child: Stack(
        children: [
          // 全屏透明背景，用于捕获点击事件
          Positioned.fill(
            child: Container(color: Colors.transparent),
          ),
          // 弹窗内容
          Positioned(
            left: widget.position.dx,
            top: widget.position.dy,
            child: GestureDetector(
              onTap: () {
                // 点击弹窗内部时不关闭弹窗
              },
              child: Material(
                elevation: 8.0,
                borderRadius: BorderRadius.circular(8.0),
                child: Container(
                    width: 400, // 固定宽度
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(8.0),
                      border: Border.all(
                        color: Theme.of(context).dividerColor,
                        width: 1.0,
                      ),
                    ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'AI建议',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Container(
                        width: 376,
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        constraints: const BoxConstraints(
                          maxHeight: 150, // 5行文本的最大高度（每行约30px）
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            widget.suggestion,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: widget.onReject,
                            child: const Text('拒绝'),
                          ),
                          const SizedBox(width: 8.0),
                          ElevatedButton(
                            onPressed: widget.onAccept,
                            child: const Text('接受'),
                          ),
                        ],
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

class CodeAiCompletionController extends ChangeNotifier {
  OverlayEntry? _overlayEntry;
  bool _isShowing = false;
  CodeAiCompletionBuilder? _builder;

  bool get isShowing => _isShowing;

  /// 设置自定义UI构建器
  void setBuilder(CodeAiCompletionBuilder? builder) {
    _builder = builder;
  }

  void showCompletion({
    required BuildContext context,
    required Offset position,
    required String suggestion,
    required VoidCallback onAccept,
    required VoidCallback onReject,
  }) {
    if (_isShowing) {
      hideCompletion();
    }

    _overlayEntry = OverlayEntry(
      builder: (context) => _CodeAiCompletionOverlay(
        position: position,
        suggestion: suggestion,
        onAccept: () {
          onAccept();
          hideCompletion();
        },
        onReject: () {
          onReject();
          hideCompletion();
        },
        builder: _builder,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _isShowing = true;
    notifyListeners();
  }

  void hideCompletion() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
    _isShowing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    hideCompletion();
    super.dispose();
  }
}