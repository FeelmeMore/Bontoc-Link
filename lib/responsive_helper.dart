import 'package:flutter/material.dart';

class ResponsiveWidget extends StatelessWidget {
  final Widget mobile;
  final Widget desktop;

  const ResponsiveWidget({super.key, required this.mobile, required this.desktop});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // You can change 800 to whatever "breakpoint" you prefer
        if (constraints.maxWidth < 800) {
          return mobile;
        } else {
          return desktop;
        }
      },
    );
  }
}