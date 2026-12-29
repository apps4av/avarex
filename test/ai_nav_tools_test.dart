import 'package:avaremp/ai/ai_nav_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('help text omits pictures and keeps headings', () {
    const String markdown = '''
# AvareX User Manual

Intro text.

![MAP tab screenshot](assets/docs/screenshots/01_map_tab.png)

## 6) PLATE Tab

Open the PLATE tab to see the airport diagram.

<img src="assets/docs/screenshots/31_plate_tab.png">

### 6.8 CSUP tab

The CSUP tab shows Chart Supplement pages.
''';

    final String text = AiNavTools.stripHelpMarkdown(markdown);
    expect(text, isNot(contains('![')));
    expect(text, isNot(contains('<img')));
    expect(text, isNot(contains('01_map_tab.png')));
    expect(text, contains('Open the PLATE tab'));

    final Map<String, Object?> toc = AiNavTools.helpResult(markdown: markdown);
    expect(toc['sections'], contains('6) PLATE Tab'));
    expect(toc['sections'], contains('6.8 CSUP tab'));

    final Map<String, Object?> plate = AiNavTools.helpResult(
      markdown: markdown,
      section: 'PLATE Tab',
    );
    expect(plate['text'], contains('Open the PLATE tab'));
    expect(plate['text'], isNot(contains('31_plate_tab.png')));
    expect(plate['text'], isNot(contains('Chart Supplement pages')));
  });

  test('plate and CSUP names match exactly or by substring', () {
    const List<String> plates = <String>['AIRPORT DIAGRAM', 'ILS RWY 16', 'RNAV (GPS) RWY 34'];
    expect(AiNavTools.matchName(plates, 'ils rwy 16'), 'ILS RWY 16');
    expect(AiNavTools.matchName(plates, 'RNAV'), 'RNAV (GPS) RWY 34');
    expect(AiNavTools.matchName(plates, 'VOR'), isNull);
  });
}
