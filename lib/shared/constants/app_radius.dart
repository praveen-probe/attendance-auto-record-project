import 'package:flutter/material.dart';

/// Consistent compact border radius scale for Repogent
class AppRadius {
  AppRadius._();

  static const double xs = 6;
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 12;
  static const double xl = 14;
  static const double xxl = 16;
  static const double xxxl = 20;
  static const double sheet = 24;

  // BorderRadius helpers
  static const BorderRadius radiusXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius radiusSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius radiusMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius radiusLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius radiusXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius radiusXxl = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius radiusXxxl = BorderRadius.all(Radius.circular(xxxl));
  static const BorderRadius radiusSheet = BorderRadius.all(Radius.circular(sheet));

  // Shape helpers
  static const RoundedRectangleBorder shapeXs = RoundedRectangleBorder(borderRadius: radiusXs);
  static const RoundedRectangleBorder shapeSm = RoundedRectangleBorder(borderRadius: radiusSm);
  static const RoundedRectangleBorder shapeMd = RoundedRectangleBorder(borderRadius: radiusMd);
  static const RoundedRectangleBorder shapeLg = RoundedRectangleBorder(borderRadius: radiusLg);
  static const RoundedRectangleBorder shapeXl = RoundedRectangleBorder(borderRadius: radiusXl);
  static const RoundedRectangleBorder shapeXxl = RoundedRectangleBorder(borderRadius: radiusXxl);
  static const RoundedRectangleBorder shapeXxxl = RoundedRectangleBorder(borderRadius: radiusXxxl);
  static const RoundedRectangleBorder shapeSheet = RoundedRectangleBorder(borderRadius: radiusSheet);
}