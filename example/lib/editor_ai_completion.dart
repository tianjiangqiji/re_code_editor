import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_editor_exmaple/menu.dart';
import 'package:re_editor_exmaple/find.dart';

class AiCompletionEditor extends StatefulWidget {
  const AiCompletionEditor({Key? key}) : super(key: key);

  @override
  State<AiCompletionEditor> createState() => _AiCompletionEditorState();
}

class _AiCompletionEditorState extends State<AiCompletionEditor> {
  late CodeLineEditingController _controller;
  late CodeAiCompletionController _aiCompletionController;
  bool _enableAiCompletion = false;
  bool _useCustomUI = false;

  @override
  void initState() {
    super.initState();
    _controller = CodeLineEditingController.fromText('''
// 欢迎使用AI补全功能！
// 按 Shift+Alt+A 触发AI补全

function calculateSum(a, b) {
  return a + b;
}

class MyClass {
  constructor() {
    // 在这里按 Shift+Alt+A 试试AI补全
  }
}

// 在任何位置按 Shift+Alt+A 都会显示 "hello,flutter" 的建议
''');
    _aiCompletionController = CodeAiCompletionController();

    // 设置自定义UI构建器
    _aiCompletionController.setBuilder(_customAiCompletionBuilder);
  }

  @override
  void dispose() {
    _controller.dispose();
    _aiCompletionController.dispose();
    super.dispose();
  }

  // 自定义AI补全UI
  Widget _customAiCompletionBuilder(
    BuildContext context,
    Offset position,
    String suggestion,
    VoidCallback onAccept,
    VoidCallback onReject,
  ) {
    return Stack(
      children: [
        // 全屏透明背景，用于捕获点击事件
        Positioned.fill(
          child: GestureDetector(
            onTap: onReject,
            child: Container(color: Colors.transparent),
          ),
        ),
        // 自定义弹窗内容
        Positioned(
          left: position.dx,
          top: position.dy,
          child: Material(
            elevation: 12.0,
            borderRadius: BorderRadius.circular(12.0),
            shadowColor: Colors.blue.withValues(alpha: 0.3),
            child: Container(
              width: 450, // 自定义宽度
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: Colors.blue.shade300,
                  width: 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 自定义标题栏
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8.0, vertical: 4.0),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.smart_toy,
                            color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'AI 智能建议',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: onReject,
                          child: Icon(Icons.close,
                              color: Colors.blue.shade700, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  // 自定义内容区域
                  Container(
                    width: 418, // 450 - 32 (左右内边距)
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8.0),
                      border:
                          Border.all(color: Colors.grey.shade200, width: 1.0),
                    ),
                    constraints: const BoxConstraints(
                      maxHeight: 200, // 自定义最大高度
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        suggestion,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  // 自定义按钮区域
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: onReject,
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('忽略建议'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: onAccept,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('应用建议'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          elevation: 2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4.0),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.blue),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '按 Shift+Alt+A 触发AI补全功能。',
                    style: TextStyle(color: Colors.blue),
                  ),
                ),
                Row(
                  children: [
                    const Text('AI补全: ', style: TextStyle(color: Colors.blue)),
                    Switch(
                      value: _enableAiCompletion,
                      onChanged: (value) {
                        setState(() {
                          _enableAiCompletion = value;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Row(
                  children: [
                    const Text('自定义UI: ', style: TextStyle(color: Colors.blue)),
                    Switch(
                      value: _useCustomUI,
                      onChanged: (value) {
                        setState(() {
                          _useCustomUI = value;
                          if (value) {
                            _aiCompletionController
                                .setBuilder(_customAiCompletionBuilder);
                          } else {
                            _aiCompletionController.setBuilder(null);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: CodeEditor(
              controller: _controller,
              aiCompletionController: _aiCompletionController,
              enableAiCompletion: _enableAiCompletion,
              style: const CodeEditorStyle(
                fontSize: 14,
                fontFamily: 'monospace',
              ),
              indicatorBuilder:
                  (context, editingController, chunkController, notifier) {
                return Row(
                  children: [
                    DefaultCodeLineNumber(
                      controller: editingController,
                      notifier: notifier,
                    ),
                    DefaultCodeChunkIndicator(
                      width: 20,
                      controller: chunkController,
                      notifier: notifier,
                    )
                  ],
                );
              },
                    findBuilder: (context, controller, readOnly) => CodeFindPanelView(controller: controller, readOnly: readOnly),
      toolbarController: const ContextMenuControllerImpl(),
              sperator: Container(
                  width: 1, color: const Color.fromARGB(255, 235, 235, 235)),
            ),
          ),
        ],
      ),
    );
  }
}
