import 'package:flutter/material.dart';

/// Displays the two-line store tagline consistently across banners and headers.
class StoreTagline extends StatelessWidget {
  const StoreTagline({
    super.key,
    this.textAlign = TextAlign.start,
    this.primaryStyle,
    this.secondaryStyle,
    this.spacing = 4,
    this.primaryMaxLines,
    this.secondaryMaxLines,
  });

  static const String primaryText =
      'Pusat Grosir & ecer Sarung Lamiri, BHS, ketjubung & Peci Rotan Gorontalo';
  static const String secondaryText = 'Kualitas Premium | harga Termurah';

  final TextAlign textAlign;
  final TextStyle? primaryStyle;
  final TextStyle? secondaryStyle;
  final double spacing;
  final int? primaryMaxLines;
  final int? secondaryMaxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          textAlign == TextAlign.center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
      children: [
        Text(
          primaryText,
          textAlign: textAlign,
          maxLines: primaryMaxLines,
          overflow: primaryMaxLines != null ? TextOverflow.ellipsis : null,
          style: primaryStyle,
        ),
        SizedBox(height: spacing),
        Text(
          secondaryText,
          textAlign: textAlign,
          maxLines: secondaryMaxLines,
          overflow: secondaryMaxLines != null ? TextOverflow.ellipsis : null,
          style: secondaryStyle,
        ),
      ],
    );
  }
}
