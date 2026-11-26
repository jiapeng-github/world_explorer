import 'package:flutter/material.dart';

/// Shows the visual and its associated choices together on a landscape tablet.
class LessonPanels extends StatelessWidget {
  const LessonPanels({super.key, required this.visual, required this.choices});

  final Widget visual;
  final Widget choices;

  static bool fitsTablet(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width >= 960 && size.width > size.height;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 900) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: visual),
            const SizedBox(width: 24),
            Expanded(flex: 5, child: choices),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [visual, const SizedBox(height: 16), choices],
      );
    },
  );
}
