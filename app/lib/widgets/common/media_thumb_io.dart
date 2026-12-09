import 'dart:io';
import 'package:flutter/material.dart';

Widget buildMediaImage(String pathOrUrl, {BoxFit fit = BoxFit.cover}) {
  if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
    return Image.network(
      pathOrUrl,
      fit: fit,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
  final file = File(pathOrUrl);
  if (!file.existsSync()) return const SizedBox.shrink();
  return Image.file(
    file,
    fit: fit,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}
