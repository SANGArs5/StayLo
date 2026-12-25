import 'package:flutter/material.dart';

/// Modern animated page indicator matching the StayLo onboarding screenshot.
/// Active page renders as an elongated rounded pill; inactive pages render as subtle circular dots.
class PageIndicator extends StatelessWidget {
  final int count;
  final int currentIndex;

  const PageIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4.0),
          width: isActive ? 26.0 : 6.0,
          height: 6.0,
          decoration: BoxDecoration(
            color: isActive
                ? Colors.white
                : Colors.white.withOpacity(0.45),
            borderRadius: BorderRadius.circular(10.0),
          ),
        );
      }),
    );
  }
}
