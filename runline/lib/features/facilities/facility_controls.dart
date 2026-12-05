import 'package:flutter/material.dart';

import 'facility.dart';
import 'facility_controller.dart';
import '../../app/app_strings.dart';
import '../../app/runline_tokens.dart';

class FacilityControls extends StatelessWidget {
  const FacilityControls({super.key, required this.controller});
  final FacilityController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MenuAnchor(
      style: const MenuStyle(alignment: AlignmentDirectional.bottomEnd),
      menuChildren: [
        for (final type in FacilityType.values)
          CheckboxMenuButton(
            key: ValueKey('facility-${type.name}'),
            value: controller.types.contains(type),
            closeOnActivate: false,
            onChanged: (_) => controller.toggle(type),
            child: Text(context.tr(type.label)),
          ),
        if (controller.loading || controller.message != null)
          SizedBox(
            width: 200,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.loading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (controller.message case final message?)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(message),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        IconButton(
                          onPressed: controller.retry,
                          tooltip: context.tr('시설 다시 조회'),
                          icon: const Icon(Icons.refresh, size: 18),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
      builder: (context, menu, _) => Material(
        color: context.tokens.card,
        shape: const CircleBorder(),
        elevation: 2,
        child: IconButton(
          tooltip: context.tr('지도 표시'),
          isSelected: menu.isOpen,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          icon: Badge.count(
            count: controller.types.length,
            isLabelVisible: controller.types.isNotEmpty,
            child: const Icon(Icons.layers_outlined),
          ),
        ),
      ),
    ),
  );
}

void showFacilityDetails(BuildContext context, Facility facility) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                facility.name.isEmpty
                    ? context.tr(facility.type.label)
                    : facility.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (facility.address.isNotEmpty) Text(facility.address),
              const SizedBox(height: 8),
              Text(
                facility.description.isEmpty
                    ? context.tr('상세 정보가 제공되지 않았습니다.')
                    : facility.description,
              ),
              if (facility.type == FacilityType.toilet &&
                  facility.coordinateSource != 'source')
                Text(context.tr('주소로 변환한 위치로 실제 입구와 차이가 있을 수 있습니다.')),
              if (facility.sourceDate != null)
                Text(context.tr('데이터 기준일 {0}', {'0': facility.sourceDate})),
              const SizedBox(height: 8),
              Text(context.tr('출처 · 행정안전부 공공데이터')),
            ],
          ),
        ),
      ),
    ),
  );
}
