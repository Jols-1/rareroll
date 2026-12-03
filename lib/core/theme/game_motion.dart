import 'package:flutter/material.dart';

/// Presentation timings never gate an economy action or reward.
abstract final class GameMotion {
  static const press = Duration(milliseconds: 90);
  static const counter = Duration(milliseconds: 240);
  static const reveal = Duration(milliseconds: 280);
  static const transition = Duration(milliseconds: 140);
  static const titleEntrance = Duration(milliseconds: 650);
  static const loadingCycle = Duration(milliseconds: 1200);
  static const burst = Duration(milliseconds: 520);
  static const cardToStack = Duration(milliseconds: 820);
  static const dealStagger = Duration(milliseconds: 110);
  static const impact = Duration(milliseconds: 180);
  static const tapFeedback = Duration(milliseconds: 440);
  static const transaction = Duration(milliseconds: 650);
  static const progressFlash = Duration(milliseconds: 180);
  static const settle = .90;
  static const impactCurve = Curves.easeOutCubic;
  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context);
}
