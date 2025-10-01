part of re_code_editor;

class _CodeShortcuts extends StatefulWidget {
  final CodeShortcutsActivatorsBuilder builder;
  final Widget child;

  const _CodeShortcuts({required this.builder, required this.child});

  @override
  State<StatefulWidget> createState() => _CodeShortcutsState();
}

class _CodeShortcutsState extends State<_CodeShortcuts> {
  late final Map<ShortcutActivator, Intent> _shortcuts;

  @override
  void initState() {
    super.initState();
    _shortcuts = {};
    _buildShortcuts();
  }

  @override
  void didUpdateWidget(_CodeShortcuts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.builder != widget.builder) {
      _buildShortcuts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        // 对于所有快捷键组合，都返回handled以防止系统触发提示音
        // 但只处理KeyDownEvent，避免影响其他事件
        if (event is KeyDownEvent) {
          // 检查是否有修饰键被按下
          final hasModifier = HardwareKeyboard.instance.logicalKeysPressed.any(
              (key) =>
                  key == LogicalKeyboardKey.altLeft ||
                  key == LogicalKeyboardKey.altRight ||
                  key == LogicalKeyboardKey.controlLeft ||
                  key == LogicalKeyboardKey.controlRight ||
                  key == LogicalKeyboardKey.metaLeft ||
                  key == LogicalKeyboardKey.metaRight ||
                  key == LogicalKeyboardKey.shiftLeft ||
                  key == LogicalKeyboardKey.shiftRight);

          if (hasModifier) {
            // 对于有修饰键的组合键，返回handled以防止系统触发提示音
            // 但仍然允许Shortcuts组件处理已定义的快捷键
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Shortcuts(shortcuts: _shortcuts, child: widget.child),
    );
  }

  void _buildShortcuts() {
    _shortcuts.clear();
    for (final CodeShortcutType type in CodeShortcutType.values) {
      if (type == CodeShortcutType.backspace) {
        if (kIsAndroid || kIsIOS) {
          continue;
        }
      }
      final List<ShortcutActivator>? activators = widget.builder.build(type);
      if (activators == null || activators.isEmpty) {
        continue;
      }
      for (final ShortcutActivator activator in activators) {
        _shortcuts[activator] = kCodeShortcutIntents[type]!;
      }
    }
    // Protect space key go to the IME.
    _shortcuts.addAll({
      const SingleActivator(LogicalKeyboardKey.space):
          const DoNothingAndStopPropagationTextIntent(),
    });
  }
}

class _CodeShortcutActions extends StatelessWidget {
  final CodeLineEditingController editingController;
  final _CodeInputController inputController;
  final CodeFindController? findController;
  final CodeCommentFormatter? commentFormatter;
  final CodeAiCompletionController? aiCompletionController;
  final Map<Type, Action<Intent>>? overrideActions;
  final bool readOnly;
  final Widget child;

  const _CodeShortcutActions({
    required this.editingController,
    required this.inputController,
    this.findController,
    this.commentFormatter,
    this.aiCompletionController,
    required this.overrideActions,
    required this.readOnly,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final Map<Type, Action<Intent>> actions = {};
    for (final Intent intent in kCodeShortcutIntents.values) {
      // Do not add editable actions when read only.
      if (intent is CodeShortcutEditableIntent && readOnly) {
        continue;
      }
      if (intent is CodeShortcutEscIntent) {
        // Do not enable ESC key when nothing the eidtor can do.
        actions[intent.runtimeType] = _EscCallbackAction(
          controller: editingController,
          findController: findController,
          onInvoke: (intent) {
            return _onAction(context, intent);
          },
        );
        continue;
      }
      actions[intent.runtimeType] = _CompoDoNothingCallbackAction(
        controller: editingController,
        onInvoke: (intent) {
          return _onAction(context, intent);
        },
      );
    }
    return Actions(actions: {
      ...actions,
      ...{
        DoNothingAndStopPropagationTextIntent:
            DoNothingAction(consumesKey: false),
      },
      if (overrideActions != null) ...overrideActions!
    }, child: child);
  }

  static final Map<Type,
      void Function(Intent intent, _CodeShortcutActions actions)> actions = {
    CodeShortcutSelectAllIntent: (intent, actions) {
      actions.editingController.selectAll();
    },
    CodeShortcutLineSelectIntent: (intent, actions) {
      actions.editingController.selectLines(
          actions.editingController.selection.baseIndex,
          actions.editingController.selection.extentIndex);
    },
    CodeShortcutCutIntent: (intent, actions) {
      actions.editingController.cut();
    },
    CodeShortcutCopyIntent: (intent, actions) {
      actions.editingController.copy();
    },
    CodeShortcutPasteIntent: (intent, actions) {
      actions.editingController.paste();
    },
    CodeShortcutUndoIntent: (intent, actions) {
      actions.editingController.undo();
    },
    CodeShortcutRedoIntent: (intent, actions) {
      actions.editingController.redo();
    },
    ShortcutLineDeleteIntent: (intent, actions) {
      actions.editingController.deleteSelectionLines(true);
    },
    ShortcutLineDeleteDirectionIntent: (intent, actions) {
      if ((intent as ShortcutLineDeleteDirectionIntent).forward) {
        actions.editingController.deleteLineForward();
      } else {
        actions.editingController.deleteLineBackward();
      }
    },
    ShortcutLineMoveIntent: (intent, actions) {
      if ((intent as ShortcutLineMoveIntent).direction ==
          VerticalDirection.up) {
        actions.editingController.moveSelectionLinesUp();
      } else {
        actions.editingController.moveSelectionLinesDown();
      }
    },
    CodeShortcutIndentIntent: (intent, actions) {
      actions.editingController.applyIndent();
    },
    CodeShortcutOutdentIntent: (intent, actions) {
      actions.editingController.applyOutdent();
    },
    CodeShortcutCommentIntent: (intent, actions) {
      final CodeLineEditingValue? value = actions.commentFormatter?.format(
          actions.editingController.value,
          actions.editingController.options.indent,
          (intent as CodeShortcutCommentIntent).single);
      if (value != null) {
        actions.editingController.runRevocableOp(() {
          actions.editingController.value = value;
        });
      }
    },
    CodeShortcutCursorMoveIntent: (intent, actions) {
      actions.editingController
          .moveCursor((intent as CodeShortcutCursorMoveIntent).direction);
    },
    CodeShortcutCursorMoveLineEdgeIntent: (intent, actions) {
      if ((intent as CodeShortcutCursorMoveLineEdgeIntent).forward) {
        actions.editingController.moveCursorToLineEnd();
      } else {
        actions.editingController.moveCursorToLineStart();
      }
    },
    CodeShortcutCursorMoveDocEdgeIntent: (intent, actions) {
      if ((intent as CodeShortcutCursorMoveDocEdgeIntent).forward) {
        actions.editingController.moveCursorToPageEnd();
      } else {
        actions.editingController.moveCursorToPageStart();
      }
    },
    CodeShortcutCursorMovePageIntent: (intent, actions) {
      if ((intent as CodeShortcutCursorMovePageIntent).forward) {
        actions.editingController.moveCursorToPageDown();
      } else {
        actions.editingController.moveCursorToPageUp();
      }
    },
    CodeShortcutCursorMoveWordBoundaryIntent: (intent, actions) {
      if ((intent as CodeShortcutCursorMoveWordBoundaryIntent).forward) {
        actions.editingController.moveCursorToWordBoundaryForward();
      } else {
        actions.editingController.moveCursorToWordBoundaryBackward();
      }
    },
    CodeShortcutSelectionExtendIntent: (intent, actions) {
      actions.editingController.extendSelection(
          (intent as CodeShortcutSelectionExtendIntent).direction);
    },
    CodeShortcutSelectionExtendLineEdgeIntent: (intent, actions) {
      if ((intent as CodeShortcutSelectionExtendLineEdgeIntent).forward) {
        actions.editingController.extendSelectionToLineEnd();
      } else {
        actions.editingController.extendSelectionToLineStart();
      }
    },
    CodeShortcutSelectionExtendPageEdgeIntent: (intent, actions) {
      if ((intent as CodeShortcutSelectionExtendPageEdgeIntent).forward) {
        actions.editingController.extendSelectionToPageEnd();
      } else {
        actions.editingController.extendSelectionToPageStart();
      }
    },
    CodeShortcutSelectionExtendWordBoundaryIntent: (intent, actions) {
      if ((intent as CodeShortcutSelectionExtendWordBoundaryIntent).forward) {
        actions.editingController.extendSelectionToWordBoundaryForward();
      } else {
        actions.editingController.extendSelectionToWordBoundaryBackward();
      }
    },
    ShortcutWordDeleteDirectionIntent: (intent, actions) {
      if ((intent as ShortcutWordDeleteDirectionIntent).forward) {
        actions.editingController.deleteWordForward();
      } else {
        actions.editingController.deleteWordBackward();
      }
    },
    CodeShortcutDeleteIntent: (intent, actions) {
      if ((intent as CodeShortcutDeleteIntent).forward) {
        actions.editingController.deleteForward();
      } else {
        actions.editingController.deleteBackward();
      }
      actions.inputController.notifyListeners();
    },
    CodeShortcutNewLineIntent: (intent, actions) {
      actions.editingController.applyNewLine();
    },
    CodeShortcutTransposeCharactersIntent: (intent, actions) {
      actions.editingController.transposeCharacters();
    },
    CodeShortcutFindIntent: (intent, actions) {
      actions.findController?.findMode();
    },
    CodeShortcutFindToggleMatchCaseIntent: (intent, actions) {
      actions.findController?.toggleCaseSensitive();
    },
    CodeShortcutFindToggleRegexIntent: (intent, actions) {
      actions.findController?.toggleRegex();
    },
    CodeShortcutReplaceIntent: (intent, actions) {
      actions.findController?.replaceMode();
    },
    CodeShortcutEscIntent: (intent, actions) {
      if (actions.findController?.value != null) {
        actions.findController?.close();
      } else {
        actions.editingController.cancelSelection();
      }
    },
    CodeShortcutAiCompletionIntent: (intent, actions) {
      // AI补全处理将在_onAction方法中处理
    }
  };

  void _handleAiCompletion(BuildContext context) async {
    if (aiCompletionController == null || readOnly) {
      return;
    }

    // 获取当前光标位置
    final selection = editingController.selection;
    if (selection.isCollapsed && selection.baseIndex < 0) {
      return;
    }

    // 获取当前光标位置的上下文（多行上下文）
    final currentLineIndex = selection.baseIndex;
    final currentLine = editingController.codeLines[currentLineIndex];
    final cursorOffsetInLine = selection.baseOffset;

    // 获取上下文字符数设置
    final contextCharCount = aiCompletionController!.contextCharCount;

    // 构建多行上下文
    final StringBuffer beforeCursorBuffer = StringBuffer();
    final StringBuffer afterCursorBuffer = StringBuffer();

    // 处理光标前的文本（包括当前行光标前的文本和之前的行）
    int remainingChars = contextCharCount;

    // 1. 首先添加之前的行（从当前行的前一行开始，向上遍历）
    // 使用临时列表存储行，然后反转顺序以保持正确的上下文顺序
    final List<String> previousLines = [];
    for (int i = currentLineIndex - 1; i >= 0 && remainingChars > 0; i--) {
      final lineText = editingController.codeLines[i].text;
      if (lineText.length <= remainingChars) {
        previousLines.add(lineText);
        remainingChars -= lineText.length + 1; // +1 是换行符
      } else {
        // 只添加行的末尾部分
        final startIndex = lineText.length - remainingChars;
        previousLines.add(lineText.substring(startIndex));
        remainingChars = 0;
      }
    }

    // 将行按正确顺序添加到缓冲区（从最早到最晚）
    for (int i = previousLines.length - 1; i >= 0; i--) {
      beforeCursorBuffer.write('${previousLines[i]}\n');
    }

    // 2. 然后添加当前行光标前的文本
    final currentLineBeforeCursor =
        currentLine.text.substring(0, cursorOffsetInLine);
    if (currentLineBeforeCursor.length <= remainingChars) {
      beforeCursorBuffer.write(currentLineBeforeCursor);
    } else {
      // 如果当前行光标前的文本太长，只添加最后部分
      final startIndex = currentLineBeforeCursor.length - remainingChars;
      beforeCursorBuffer.write(currentLineBeforeCursor.substring(startIndex));
    }

    // 处理光标后的文本（包括当前行光标后的文本和之后的行）
    remainingChars = contextCharCount;

    // 1. 首先添加当前行光标后的文本
    final currentLineAfterCursor =
        currentLine.text.substring(cursorOffsetInLine);
    if (currentLineAfterCursor.length <= remainingChars) {
      afterCursorBuffer.write(currentLineAfterCursor);
      remainingChars -= currentLineAfterCursor.length;

      // 2. 然后添加之后的行（从当前行的下一行开始，向下遍历）
      for (int i = currentLineIndex + 1;
          i < editingController.codeLines.length && remainingChars > 0;
          i++) {
        final lineText = editingController.codeLines[i].text;
        if (lineText.length <= remainingChars) {
          // 在后面添加换行符和行文本
          afterCursorBuffer.write('\n$lineText');
          remainingChars -= lineText.length + 1; // +1 是换行符
        } else {
          // 只添加行的开头部分
          final endIndex = remainingChars;
          afterCursorBuffer.write('\n${lineText.substring(0, endIndex)}');
          remainingChars = 0;
        }
      }
    } else {
      // 如果当前行光标后的文本太长，只添加开头部分
      final endIndex = remainingChars;
      afterCursorBuffer.write(currentLineAfterCursor.substring(0, endIndex));
    }

    // 获取最终的光标前后文本
    final textBeforeCursor = beforeCursorBuffer.toString();
    final textAfterCursor = afterCursorBuffer.toString();

    // 创建光标位置对象
    final cursorPosition = CodeLinePosition(
      index: selection.baseIndex,
      offset: selection.baseOffset,
      affinity: selection.baseAffinity,
    );

    // 计算弹窗位置（根据光标位置计算，并自动调整避免溢出）
    final _CodeFieldRender? render = inputController._editorKey?.currentContext
        ?.findRenderObject() as _CodeFieldRender?;
    Offset position = const Offset(100, 100); // 默认位置

    if (render != null) {
      final cursorScreenOffset =
          render.calculateTextPositionScreenOffset(cursorPosition, false);
      if (cursorScreenOffset != null) {
        // 获取屏幕尺寸
        final MediaQueryData mediaQuery = MediaQuery.of(context);
        final double screenWidth = mediaQuery.size.width;
        final double screenHeight = mediaQuery.size.height;

        // 弹窗尺寸估算（根据UI组件定义）
        const double popupWidth = 400;
        const double popupHeight = 250;

        // 默认位置为光标右下角
        double popupX = cursorScreenOffset.dx;
        double popupY = cursorScreenOffset.dy;

        // 检查是否会超出右边界
        if (popupX + popupWidth > screenWidth) {
          // 超出右边界，尝试显示在左侧
          popupX = cursorScreenOffset.dx - popupWidth;

          // 如果左侧也放不下，则贴右边界显示
          if (popupX < 0) {
            popupX = screenWidth - popupWidth;
          }
        }

        // 检查是否会超出下边界
        if (popupY + popupHeight > screenHeight) {
          // 超出下边界，尝试显示在上侧
          popupY = cursorScreenOffset.dy - popupHeight;

          // 如果上侧也放不下，则贴下边界显示
          if (popupY < 0) {
            popupY = screenHeight - popupHeight;
          }
        }

        // 确保不会超出左边界和上边界
        popupX = max(0, popupX);
        popupY = max(0, popupY);

        position = Offset(popupX, popupY);
      }
    }

    // 显示加载中的提示
    aiCompletionController!.showCompletion(
      context: context,
      position: position,
      suggestion: '正在获取AI建议...',
      onAccept: () {
        // 加载状态下不接受操作
      },
      onReject: () {
        // 加载状态下可以关闭弹窗
        aiCompletionController!.hideCompletion();
      },
    );

    try {
      // 通过回调函数获取AI建议
      final suggestion = await aiCompletionController!
          .requestCompletion(textBeforeCursor, textAfterCursor, cursorPosition);

      // 关闭加载提示
      aiCompletionController!.hideCompletion();

      // 显示AI建议
      aiCompletionController!.showCompletion(
        context: context,
        position: position,
        suggestion: suggestion,
        onAccept: () {
          // 在光标位置插入建议文本
          editingController.replaceSelection(suggestion);
        },
        onReject: () {
          // 拒绝建议，不做任何操作
        },
      );
    } catch (e) {
      // 关闭加载提示
      aiCompletionController!.hideCompletion();

      // 显示错误信息
      aiCompletionController!.showCompletion(
        context: context,
        position: position,
        suggestion: '获取AI建议失败: $e',
        onAccept: () {
          // 错误状态下不接受操作
        },
        onReject: () {
          // 关闭错误提示
          aiCompletionController!.hideCompletion();
        },
      );
    }
  }

  Object? _onAction(BuildContext context, Intent intent) {
    final Action<Intent>? action = Actions.maybeFind(context, intent: intent);
    if (action != null &&
        action.isActionEnabled &&
        action.consumesKey(intent)) {
      if (action is CallbackAction) {
        action.invoke(intent);
      }
      return null;
    }
    if (intent is CodeShortcutEditableIntent && readOnly) {
      return null;
    }
    if (editingController.isComposing) {
      return null;
    }

    // 特殊处理AI补全
    if (intent is CodeShortcutAiCompletionIntent) {
      _handleAiCompletion(context);
      return intent;
    }

    bool keepAutoCompleteState = intent is CodeShortcutDeleteIntent;
    final handler = actions[intent.runtimeType];
    if (handler != null) {
      handler(intent, this);
    }
    if (!keepAutoCompleteState) {
      final _CodeAutocompleteState? autocompleteState =
          context.findAncestorStateOfType<_CodeAutocompleteState>();
      autocompleteState?.dismiss();
    }

    // 对于未定义的快捷键，返回null以防止系统触发提示音
    // 这样可以确保所有快捷键都被"消耗"，即使它们没有对应的处理程序
    return null;
  }
}

class _CompoDoNothingCallbackAction<T extends Intent>
    extends CallbackAction<T> {
  final CodeLineEditingController controller;

  _CompoDoNothingCallbackAction({
    required this.controller,
    required super.onInvoke,
  });

  @override
  bool consumesKey(T intent) {
    // 对于所有意图，都返回true以消耗按键事件，防止系统触发"未知快捷键"提示音
    return !controller.isComposing;
  }
}

class _EscCallbackAction<T extends Intent> extends CallbackAction<T> {
  final CodeLineEditingController controller;
  final CodeFindController? findController;

  _EscCallbackAction({
    required this.controller,
    required this.findController,
    required super.onInvoke,
  });

  @override
  bool isEnabled(T intent) {
    return !controller.isComposing &&
        (findController?.value != null || !controller.selection.isCollapsed);
  }
}
