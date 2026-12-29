import 'package:avaremp/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Menu and Center stay on one line at Galaxy S21 FE size', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final double scale in <double>[1.0, 1.15, 1.3]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 780),
              devicePixelRatio: 3,
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: Builder(
                builder: (BuildContext context) {
                  return Row(
                    children: [
                      TextButton(
                        onPressed: () {},
                        style: Constants.bottomLabelButtonStyle(context),
                        child: Constants.bottomLabel('Menu'),
                      ),
                      TextButton(
                        onPressed: () {},
                        style: Constants.bottomLabelButtonStyle(context),
                        child: Constants.bottomLabel('Center'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      for (final String label in <String>['Menu', 'Center']) {
        final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.text(label));
        expect(
          paragraph.size.height,
          lessThan(Constants.bottomLabelSize * scale * 1.6),
          reason: '$label wrapped at text scale $scale, height=${paragraph.size.height}',
        );
      }
    }
  });
}
