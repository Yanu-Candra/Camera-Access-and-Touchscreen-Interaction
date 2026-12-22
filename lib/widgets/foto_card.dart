import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

/// Kartu satu foto pada galeri dokumentasi.
class FotoCard extends StatelessWidget {
  const FotoCard({
    super.key,
    required this.foto,
    required this.onTap,
    this.onLongPress,
    this.terpilih = false,
  });
  final FotoDokumentasi foto;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    final warnaUtama = Theme.of(context).colorScheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: terpilih
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: warnaUtama, width: 3),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(foto.pathFoto),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(Icons.broken_image, size: 40),
                      );
                    },
                  ),
                  if (terpilih) ...[
                    Container(color: warnaUtama.withValues(alpha: 0.25)),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: warnaUtama,
                        child: const Icon(
                          Icons.check,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                foto.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
