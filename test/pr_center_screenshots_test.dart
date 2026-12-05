import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/pr_center/page.dart';
import 'pr_center_native_test.dart' as fixtures;
import 'package:ustoz_jurnalist/ui/design.dart';
void main() {
 testWidgets('Capture actual Flutter rendering with explicitly synthetic transport', (t) async {
  t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;
  addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
  await t.runAsync(() async { for(final pair in [('Roboto','assets/fonts/Roboto-Regular.ttf'),('MaterialIcons','fonts/MaterialIcons-Regular.otf')]) { final loader=FontLoader(pair.$1)..addFont(rootBundle.load(pair.$2));await loader.load(); } });
  final api=fixtures.api();await t.runAsync(api.connect);
  final out=Directory('docs/pr_native_final_20261206/screenshots');await t.runAsync(() => out.create(recursive:true));
  for(final kind in ['monitoring','monitoring-comments','comments','publish','press','work','plan']) {
   final key=GlobalKey();
   await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:appTheme(),home:kind.startsWith('monitoring')?PrCenterPage(api:api):PrModulePage(api:api,kind:kind,key:ValueKey(kind)))));
   await t.pumpAndSettle();
   if(kind=='monitoring-comments') { await t.tap(find.byKey(const ValueKey('pr-facebook-comments')));await t.pumpAndSettle(); }
   expect(t.takeException(),isNull);
   final boundary=key.currentContext!.findRenderObject() as RenderRepaintBoundary;
   await t.runAsync(()async { final image=await boundary.toImage();final bytes=await image.toByteData(format:ui.ImageByteFormat.png);await File('${out.path}/$kind-390.png').writeAsBytes(bytes!.buffer.asUint8List());image.dispose();});
  }
  await t.pumpWidget(const SizedBox());api.close();
 });
}
