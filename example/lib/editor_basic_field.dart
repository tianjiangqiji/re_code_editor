import 'package:flutter/material.dart';
import 'package:re_code_editor/re_code_editor.dart';
import 'find.dart';

class BasicField extends StatelessWidget {
  const BasicField({super.key});

  @override
  Widget build(BuildContext context) {
    return CodeEditor(
      wordWrap: false,
      controller: CodeLineEditingController.fromText(
          ('${'Hello Reqable💐👏 ' * 10}\n') * 100),
      findBuilder: (context, controller, readOnly) => CodeFindPanelView(
        controller: controller,
        readOnly: readOnly,
      ),
    );
  }
}
