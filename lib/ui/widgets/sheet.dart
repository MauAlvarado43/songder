import 'package:flutter/material.dart';

/// Bottom sheet that grows with its content up to most of the screen.
Future<void> showAppSheet(BuildContext context, List<Widget> Function(BuildContext) slivers) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .82),
        child: Builder(
          builder: (context) => CustomScrollView(
            shrinkWrap: true,
            slivers: [
              for (final s in slivers(context))
                SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 20), sliver: s),
              SliverToBoxAdapter(child: SizedBox(height: 20 + MediaQuery.paddingOf(context).bottom)),
            ],
          ),
        ),
      ),
    ),
  );
}
