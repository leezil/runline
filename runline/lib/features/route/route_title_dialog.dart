import 'package:flutter/material.dart';

Future<String?> showRouteTitleDialog(
  BuildContext context, {
  required String initialTitle,
  required bool editing,
}) => showDialog<String>(
  context: context,
  builder: (context) {
    final form = GlobalKey<FormState>();
    var title = initialTitle;
    void submit() {
      if (form.currentState!.validate()) Navigator.pop(context, title.trim());
    }

    return AlertDialog(
      title: Text(editing ? '루트 제목 수정' : '루트 저장'),
      content: Form(
        key: form,
        child: TextFormField(
          initialValue: initialTitle,
          autofocus: true,
          maxLength: 40,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: '루트 제목'),
          onChanged: (value) => title = value,
          onFieldSubmitted: (_) => submit(),
          validator: (value) =>
              value == null || value.trim().isEmpty ? '제목을 입력해 주세요.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(onPressed: submit, child: const Text('저장')),
      ],
    );
  },
);
