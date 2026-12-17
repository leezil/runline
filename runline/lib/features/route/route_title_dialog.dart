import 'package:flutter/material.dart';

import '../../app/app_strings.dart';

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
      title: Text(context.tr(editing ? '루트 제목 수정' : '루트 저장')),
      content: Form(
        key: form,
        child: TextFormField(
          initialValue: initialTitle,
          autofocus: true,
          maxLength: 40,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: context.tr('루트 제목')),
          onChanged: (value) => title = value,
          onFieldSubmitted: (_) => submit(),
          validator: (value) => value == null || value.trim().isEmpty
              ? context.tr('제목을 입력해 주세요.')
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('취소')),
        ),
        FilledButton(onPressed: submit, child: Text(context.tr('저장'))),
      ],
    );
  },
);
