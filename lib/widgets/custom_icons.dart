import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CustomIcons {
  static Widget rollOfPaper({
    double? size,
    Color? color,
  }) {
    return SvgPicture.asset(
      'assets/images/roll-of-paper.svg',
      width: size ?? 24,
      height: size ?? 24,
      colorFilter: color != null 
        ? ColorFilter.mode(color, BlendMode.srcIn) 
        : null,
    );
  }
}