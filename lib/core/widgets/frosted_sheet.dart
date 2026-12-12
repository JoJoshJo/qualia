import 'package:flutter/material.dart';

import '../theme/qualia_colors.dart';
import 'frost.dart';

/// A bottom sheet on frosted glass (blur 16, or nearly opaque when blur is
/// off). For menus and pickers; forms keep the plain sheet.
Future<T?> showFrostedSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = false,
  bool isScrollControlled = false,
  bool useSafeArea = false,

  /// Draw a drag handle (off when the content has its own).
  bool handle = true,
}) {
  const radius = BorderRadius.vertical(top: Radius.circular(28));
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    backgroundColor: Colors.transparent,
    elevation: 0,
    showDragHandle: false,
    builder: (context) => Frost(
      borderRadius: radius,
      border: Border(top: BorderSide(color: context.colors.glassBorder)),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (handle)
              Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(color: context.colors.textSubtle, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Flexible(child: builder(context)),
          ],
        ),
      ),
    ),
  );
}
