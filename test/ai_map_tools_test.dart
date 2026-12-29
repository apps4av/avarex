import 'package:avaremp/ai/ai_map_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('layer and weather product names resolve from pilot wording', () {
    const List<String> layers = <String>['Nav', 'Weather', 'Traffic', 'Instruments'];
    const List<String> products = <String>['ADS-B Radar', 'Radar', 'Ceiling', 'Wind Vectors'];

    expect(AiMapTools.resolveName(layers, 'weather layer', AiMapTools.layerAliases), 'Weather');
    expect(AiMapTools.resolveName(products, 'radar', AiMapTools.productAliases), 'Radar');
    expect(AiMapTools.resolveName(products, 'ADS-B Radar', AiMapTools.productAliases), 'ADS-B Radar');
    expect(AiMapTools.resolveName(products, 'nexrad', AiMapTools.productAliases), 'Radar');
    expect(AiMapTools.onArg(<String, Object?>{}), isTrue);
    expect(AiMapTools.onArg(<String, Object?>{'on': false}), isFalse);
  });
}
