import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';

class AiCompletionEditor extends StatefulWidget {
  const AiCompletionEditor({Key? key}) : super(key: key);

  @override
  State<AiCompletionEditor> createState() => _AiCompletionEditorState();
}

class _AiCompletionEditorState extends State<AiCompletionEditor> {
  late CodeLineEditingController _controller;
  late CodeAiCompletionController _aiCompletionController;
  bool _enableAiCompletion = false;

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
  }

  @override
  void dispose() {
    _controller.dispose();
    _aiCompletionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '按 Shift+Alt+A 触发AI补全功能。当前会显示 "hello,flutter" 作为建议。',
                    style: const TextStyle(color: Colors.blue),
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
                      activeColor: Colors.blue,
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
              indicatorBuilder: (context, editingController, chunkController, notifier) {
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
            ),
          ),
        ],
      ),
    );
  }
}