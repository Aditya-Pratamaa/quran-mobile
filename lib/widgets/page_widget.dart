import 'dart:ui';

import 'package:flutter/material.dart';

class PageWidget extends StatelessWidget {

  final Widget child;

  const PageWidget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF6F9FC),
      body: Stack(children: [
        Positioned(
          top: -80,
          left: -80,
          child: _blurCircle(),
        ),
        Positioned(
          bottom: -80,
          right: -80,
          child: _blurCircle(),
        ),
        SafeArea(child: child)
      ]),
    );
  }

  Container _blurCircle() {
    return Container(
      width: 161,
      height: 161,
      decoration: BoxDecoration(
        color: Color(0xFF87D1A4),
        borderRadius: BorderRadius.circular(80),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
        child: Container()
      ),
    );
  }
}
