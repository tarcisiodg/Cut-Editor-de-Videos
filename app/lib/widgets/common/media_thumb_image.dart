import 'package:flutter/material.dart';
import 'media_thumb_io.dart'
    if (dart.library.html) 'media_thumb_web.dart' as impl;

Widget buildMediaImage(String pathOrUrl, {BoxFit fit = BoxFit.cover}) =>
    impl.buildMediaImage(pathOrUrl, fit: fit);
