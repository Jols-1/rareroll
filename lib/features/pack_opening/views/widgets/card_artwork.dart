import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/card_definition.dart';
import 'pixel_art.dart';

class CardArtwork extends StatelessWidget {
  const CardArtwork({super.key, required this.card, this.size = 80});
  final CardDefinition card;
  final double size;
  @override
  Widget build(BuildContext context) {
    const missing = Icon(
      Icons.broken_image_outlined,
      semanticLabel: 'Artwork unavailable',
    );
    return SizedBox(
      width: size,
      height: size,
      child: card.assetPath != null
          ? SvgPicture.asset(card.assetPath!, semanticsLabel: card.name)
          : card.imageBytes != null
          ? Image.memory(
              card.imageBytes!,
              fit: BoxFit.contain,
              semanticLabel: card.name,
              errorBuilder: (_, error, stack) => missing,
            )
          : card.imageUri != null
          ? Image.network(
              card.imageUri.toString(),
              fit: BoxFit.contain,
              semanticLabel: card.name,
              errorBuilder: (_, error, stack) => missing,
            )
          : PixelArt(cardArt: card.art),
    );
  }
}
