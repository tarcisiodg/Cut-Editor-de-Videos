import 'package:flutter/material.dart';

Widget buildMediaImage(String pathOrUrl, {BoxFit fit = BoxFit.cover}) {
  if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
    return Image.network(
      pathOrUrl,
      fit: fit,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
  return const SizedBox.shrink();
}
