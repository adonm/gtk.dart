import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart' as ffi;

import 'gtk_icon.dart';
import 'libgtk.dart';
import 'libgtk.g.dart' as ffi;

const kGtkDefaultIconTheme = 'hicolor';

/// Real implementation of [GtkIcon] that delegates to GTK.
class GtkIconImpl implements GtkIcon {
  GtkIconImpl({String? themeName}) : _themeOverride = themeName;

  final String? _themeOverride;

  @override
  String get themeName {
    if (_themeOverride != null) {
      return _themeOverride!;
    }
    return ffi.using((arena) {
      final ffi.Pointer<ffi.GValue> value = arena<ffi.GValue>();
      lib.g_object_get_property(
        lib.gtk_settings_get_default().cast(),
        'gtk-icon-theme-name'.toNativeUtf8(allocator: arena).cast(),
        value,
      );
      final Object? obj = value.toDartObject();
      return (obj is String && obj.isNotEmpty) ? obj : kGtkDefaultIconTheme;
    });
  }

  @override
  String? findIcon(String name, {int size = 48, int scale = 1}) {
    return iconLookup.findIcon(
      name,
      size: size,
      scale: scale,
      themeName: _themeOverride,
    );
  }
}
