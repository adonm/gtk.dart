import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart' as ffi;
import 'package:meta/meta.dart';

import 'gtk_icon_lookup.dart';
import 'libgtk.g.dart';

enum GtkMajorVersion { gtk3, gtk4 }

class GtkProcessBindings {
  GtkProcessBindings._(this.version, this.lib, this.iconLookup);

  factory GtkProcessBindings.fromLookup({
    required NativeSymbolLookup lookup,
    required bool Function(String symbolName) providesSymbol,
  }) {
    final bool hasGtk3 = providesSymbol('gtk_icon_theme_get_default');
    final bool hasGtk4 = providesSymbol('gtk_icon_theme_get_for_display');
    if (hasGtk3 == hasGtk4) {
      final detected = hasGtk3 ? 'both GTK 3 and GTK 4' : 'neither GTK 3 nor GTK 4';
      throw StateError(
        'The process exposes $detected. Exactly one GTK major version must be loaded.',
      );
    }

    final lib = LibGtk.fromLookup(lookup);
    return hasGtk3
        ? GtkProcessBindings._(
            GtkMajorVersion.gtk3,
            lib,
            Gtk3IconLookup(lib),
          )
        : GtkProcessBindings._(
            GtkMajorVersion.gtk4,
            lib,
            Gtk4IconLookup(Gtk4IconBindings.fromLookup(lookup)),
          );
  }

  final GtkMajorVersion version;
  final LibGtk lib;
  final GtkIconLookup iconLookup;
}

GtkProcessBindings? _processBindings;
LibGtk? _lib;
GtkIconLookup? _iconLookup;

GtkProcessBindings get _bindings {
  return _processBindings ??= _loadProcessBindings();
}

GtkProcessBindings _loadProcessBindings() {
  final process = ffi.DynamicLibrary.process();
  return GtkProcessBindings.fromLookup(
    lookup: process.lookup,
    providesSymbol: process.providesSymbol,
  );
}

LibGtk get lib => _lib ?? _bindings.lib;
GtkIconLookup get iconLookup => _iconLookup ?? _bindings.iconLookup;

@visibleForTesting
void overrideLibGtkForTesting(LibGtk lib) {
  _lib = lib;
  _iconLookup = Gtk3IconLookup(lib);
}

extension GValueX on ffi.Pointer<GValue> {
  Object? toDartObject() {
    switch (ref.g_type) {
      case G_TYPE_BOOLEAN:
        return lib.g_value_get_boolean(this) != 0;
      case G_TYPE_CHAR:
        return lib.g_value_get_schar(this);
      case G_TYPE_UCHAR:
        return lib.g_value_get_uchar(this);
      case G_TYPE_INT:
        return lib.g_value_get_int(this);
      case G_TYPE_UINT:
        return lib.g_value_get_uint(this);
      case G_TYPE_LONG:
        return lib.g_value_get_long(this);
      case G_TYPE_ULONG:
        return lib.g_value_get_ulong(this);
      case G_TYPE_INT64:
        return lib.g_value_get_int64(this);
      case G_TYPE_UINT64:
        return lib.g_value_get_uint64(this);
      case G_TYPE_FLOAT:
        return lib.g_value_get_float(this);
      case G_TYPE_DOUBLE:
        return lib.g_value_get_double(this);
      case G_TYPE_STRING:
        return lib.g_value_get_string(this).cast<ffi.Utf8>().toDartString();
    }
    return null;
  }
}

extension ObjectX on Object {
  ffi.Pointer<GValue> toNativeGValue({required ffi.Allocator allocator}) {
    switch (runtimeType) {
      case bool:
        final ffi.Pointer<GValue> gvalue = allocator<GValue>();
        lib.g_value_init(gvalue, G_TYPE_BOOLEAN);
        lib.g_value_set_boolean(gvalue, this as bool ? 1 : 0);
        return gvalue;
      case int:
        final ffi.Pointer<GValue> gvalue = allocator<GValue>();
        lib.g_value_init(gvalue, G_TYPE_INT64);
        lib.g_value_set_int64(gvalue, this as int);
        return gvalue;
      case double:
        final ffi.Pointer<GValue> gvalue = allocator<GValue>();
        lib.g_value_init(gvalue, G_TYPE_DOUBLE);
        lib.g_value_set_double(gvalue, this as double);
        return gvalue;
      case String:
        final ffi.Pointer<GValue> gvalue = allocator<GValue>();
        lib.g_value_init(gvalue, G_TYPE_STRING);
        lib.g_value_set_string(gvalue, (this as String).toNativeUtf8(allocator: allocator).cast());
        return gvalue;
      default:
        throw UnsupportedError('Unsupported type: $runtimeType');
    }
  }
}
