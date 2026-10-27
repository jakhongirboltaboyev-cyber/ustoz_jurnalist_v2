export 'local_repository_base.dart';
export 'local_repository_native.dart'
    if (dart.library.js_interop) 'local_repository_web.dart';
