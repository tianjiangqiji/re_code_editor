import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_editor_exmaple/menu.dart';
import 'package:re_editor_exmaple/find.dart';
import 'package:openai_dart/openai_dart.dart';

class AiCompletionEditor extends StatefulWidget {
  const AiCompletionEditor({Key? key}) : super(key: key);
  // AI补全编辑器组件
  // 提供带有AI补全功能的代码编辑器

  @override
  State<AiCompletionEditor> createState() => _AiCompletionEditorState();
}

class _AiCompletionEditorState extends State<AiCompletionEditor> {
  late CodeLineEditingController _controller;
  late CodeAiCompletionController _aiCompletionController;
  bool _enableAiCompletion = false;
  bool _useCustomUI = false;
  int _contextCharCount = 50; // 默认上下文字符数为50
  
  // OpenAI配置
  String _openaiUrl = 'https://api.openai.com/v1'; // OpenAI API URL
  final String _openaiApiKey = 'sk-xxxxxxx'; // 替换为您的OpenAI API密钥
  String _openaiModel = 'DeepSeek-V3.1'; // 使用的模型
  late OpenAIClient _openaiClient; // OpenAI客户端

  @override
void initState() {
  super.initState();
  // 初始化编辑器和AI补全控制器
  _controller = CodeLineEditingController.fromText('''
// 欢迎使用AI补全功能！
// 按 Ctrl+Q 触发AI补全

function calculateSum(a, b) {
  return a + b;
}

class MyClass {
  constructor() {
    // 在这里按 Ctrl+Q 试试AI补全
  }
}

// 在任何位置按 Ctrl+Q 都会显示AI建议
''');
  _aiCompletionController = CodeAiCompletionController();
  // 设置上下文字符数，用于确定AI补全时获取的上下文长度
  _aiCompletionController.setContextCharCount(_contextCharCount);

  // 只有在启用自定义UI时才设置自定义UI构建器
  if (_useCustomUI) {
    _aiCompletionController.setBuilder(_customAiCompletionBuilder);
  }
  
  // 设置AI补全回调函数，这是连接AI服务的核心接口
  _aiCompletionController.setCompletionCallback(_aiCompletionHandler);
  
  // 初始化OpenAI客户端
    _openaiClient = OpenAIClient(
      baseUrl: _openaiUrl,
      apiKey: _openaiApiKey,
    );
}

  /// AI补全处理函数
  /// 
  /// 当用户触发AI补全时（例如按Ctrl+Q），此函数会被调用
  /// 它接收当前代码上下文，并返回AI生成的补全建议
  Future<String> _aiCompletionHandler(
    String textBeforeCursor, // 光标前的文字
    String textAfterCursor, // 光标后的文字
    CodeLinePosition cursorPosition, // 光标位置信息
  ) async {
    // 如果未启用AI补全，返回空字符串
    if (!_enableAiCompletion) {
      return '';
    }
    
    try {
      // 构建发送给OpenAI的提示词
      final prompt = _buildPrompt(textBeforeCursor, textAfterCursor);
      
      // 调用OpenAI API获取补全建议
      final response = await _openaiClient.createChatCompletion(
        request: CreateChatCompletionRequest(
          model: ChatCompletionModel.modelId(_openaiModel),
          messages: [
            const ChatCompletionMessage.system(
              content: '你是一个专业的编程助手，擅长提供代码补全建议。请根据提供的代码上下文，给出简洁、准确且符合当前编程语言语法的代码补全建议。',
            ),
            ChatCompletionMessage.user(
              content: ChatCompletionUserMessageContent.string(prompt),
            ),
          ],
          maxTokens: 150, // 限制生成内容的长度
          temperature: 0.2, // 降低随机性，使输出更加确定
        ),
      );
      
      // 解析API响应，提取补全建议
      final content = response.choices.first.message.content;
      if (content == null || content.isEmpty) {
        return '';
      }
      
      // 返回API生成的补全建议
      return content.trim();
    } catch (e) {
      // 如果API调用失败，打印错误并返回空字符串
      debugPrint('AI补全失败: $e');
      return '';
    }
  }
  
  /// 构建发送给OpenAI的提示词
  String _buildPrompt(String textBeforeCursor, String textAfterCursor) {
    // 构建提示词
    return '''
请根据以下代码上下文，提供合适的代码补全建议：

```dart
$textBeforeCursor[光标位置]$textAfterCursor
```

请提供简洁、准确且符合当前编程语言语法的代码补全建议。
请直接返回补全的代码，不要包含解释或其他文本。
''';
  }

  @override
  void dispose() {
    // 释放控制器资源，防止内存泄漏
    _controller.dispose();
    _aiCompletionController.dispose();
    super.dispose();
  }

  // 自定义AI补全UI构建器
  // 此方法用于创建自定义的AI补全界面，包括弹窗样式、按钮和交互逻辑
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
    // 构建编辑器界面，包括控制面板和代码编辑区域
    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4.0),
            color: Colors.blue.shade50,
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '按 Ctrl+Q 触发AI补全功能。开启AI补全后，可在编辑器中按此快捷键获取AI代码建议。',
                        style: TextStyle(color: Colors.blue),
                      ),
                    ),
                    Row(
                      children: [
                        const Text('AI补全: ', style: TextStyle(color: Colors.blue)),
                        // 控制是否启用AI补全功能的开关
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
                        // 控制是否使用自定义AI补全界面的开关
                        Switch(
                          value: _useCustomUI,
                          onChanged: (value) {
                            setState(() {
                              _useCustomUI = value;
                              if (value) {
                                // 启用自定义UI构建器
                                _aiCompletionController
                                    .setBuilder(_customAiCompletionBuilder);
                              } else {
                                // 禁用自定义UI构建器，使用默认界面
                                _aiCompletionController.setBuilder(null);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const SizedBox(width: 32), // 与上方图标对齐
                    const Text('上下文字符数: ', style: TextStyle(color: Colors.blue)),
                    // 控制AI补全时获取的上下文长度的滑块
                    SizedBox(
                      width: 100,
                      child: Slider(
                        value: _contextCharCount.toDouble(),
                        min: 10,
                        max: 200,
                        divisions: 19,
                        label: _contextCharCount.toString(),
                        onChanged: (value) {
                          setState(() {
                            _contextCharCount = value.toInt();
                            // 更新AI补全控制器的上下文字符数
                            _aiCompletionController.setContextCharCount(_contextCharCount);
                          });
                        },
                      ),
                    ),
                    Text(_contextCharCount.toString(), style: const TextStyle(color: Colors.blue)),
                    const SizedBox(width: 16),
                    const Text('OpenAI API密钥: ', style: TextStyle(color: Colors.blue)),
                    // API密钥输入框
                    SizedBox(
                      width: 300,
                      child: TextField(
                        obscureText: true, // 隐藏输入的API密钥
                        decoration: InputDecoration(
                          hintText: '输入您的OpenAI API密钥',
                          hintStyle: TextStyle(color: Colors.grey.shade400),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        style: const TextStyle(fontSize: 14),
                        onChanged: (value) {
                          // 当API密钥改变时，更新OpenAI客户端
                          setState(() {
                            if (value.isNotEmpty) {
                              _openaiClient = OpenAIClient(
                                baseUrl: _openaiUrl,
                                apiKey: value,
                              );
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text('API URL: ', style: TextStyle(color: Colors.blue)),
                    // API URL输入框
                    SizedBox(
                      width: 300,
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: '输入API URL',
                          hintStyle: TextStyle(color: Colors.grey.shade400),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        style: const TextStyle(fontSize: 14),
                        controller: TextEditingController(text: _openaiUrl),
                        onChanged: (value) {
                          // 当API URL改变时，更新OpenAI客户端
                          setState(() {
                            if (value.isNotEmpty) {
                              _openaiUrl = value;
                              _openaiClient = OpenAIClient(
                                baseUrl: value,
                                apiKey: _openaiApiKey,
                              );
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('模型: ', style: TextStyle(color: Colors.blue)),
                    // 模型选择下拉框
                    DropdownButton<String>(
                      value: _openaiModel,
                      style: const TextStyle(color: Colors.blue),
                      underline: Container(
                        height: 2,
                        color: Colors.blue,
                      ),
                      onChanged: (String? newValue) {
                        setState(() {
                          if (newValue != null) {
                            _openaiModel = newValue;
                          }
                        });
                      },
                      items: <String>['DeepSeek-V3.1', 'DeepSeek-R1-0528']
                          .map<DropdownMenuItem<String>>((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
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
