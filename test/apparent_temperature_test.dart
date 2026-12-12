// 体感温度公式的正确性验证
//
// 基准取自澳大利亚气象局（BOM）/ Steadman (1994) 的公开例题：
// 干球 10°C、相对湿度 70% 时，水汽压 e = 8.58 hPa。
//   · 风速 5 m/s（18 km/h） → AT ≈ 5.3°C
//   · 风速 10 m/s（36 km/h）→ AT ≈ 1.8°C
// 公式：AT = Ta + 0.33·e − 0.70·ws − 4.00

import 'package:flutter_test/flutter_test.dart';
import 'package:jishiweather/engine/apparent_temperature.dart';

void main() {
  group('体感温度 · BOM / Steadman 1994', () {
    test('例题 1：10°C / 70% / 18 km/h → 约 5.3°C', () {
      final at = ApparentTemperature.calculate(
        temperature: 10,
        humidity: 70,
        windSpeedKmh: 18,
      );
      expect(at, isNotNull);
      expect(at!, closeTo(5.3, 0.2));
    });

    test('例题 2：10°C / 70% / 36 km/h → 约 1.8°C（风更大更冷）', () {
      final at = ApparentTemperature.calculate(
        temperature: 10,
        humidity: 70,
        windSpeedKmh: 36,
      );
      expect(at!, closeTo(1.8, 0.2));
    });

    test('风越大体感越低（单调性）', () {
      final calm = ApparentTemperature.calculate(temperature: 5, humidity: 60, windSpeedKmh: 0)!;
      final breeze = ApparentTemperature.calculate(temperature: 5, humidity: 60, windSpeedKmh: 20)!;
      final gale = ApparentTemperature.calculate(temperature: 5, humidity: 60, windSpeedKmh: 40)!;
      expect(breeze < calm, isTrue);
      expect(gale < breeze, isTrue);
    });

    test('高温高湿时体感高于气温', () {
      final at = ApparentTemperature.calculate(
        temperature: 30,
        humidity: 80,
        windSpeedKmh: 0,
      )!;
      expect(at, greaterThan(30));
    });

    test('低温干燥有风时体感低于气温', () {
      final at = ApparentTemperature.calculate(
        temperature: -2,
        humidity: 40,
        windSpeedKmh: 30,
      )!;
      expect(at, lessThan(-2));
    });

    test('气温缺失返回 null（不编造数值）', () {
      expect(ApparentTemperature.calculate(humidity: 60, windSpeedKmh: 10), isNull);
    });

    test('湿度与风速缺失时退化计算，不崩', () {
      final at = ApparentTemperature.calculate(temperature: 20);
      expect(at, isNotNull);
      expect(at!.isFinite, isTrue);
    });

    test('输入越界会被夹住（湿度 >100、风速过大）', () {
      final weird = ApparentTemperature.calculate(
        temperature: 25,
        humidity: 300,
        windSpeedKmh: 9999,
      );
      expect(weird, isNotNull);
      expect(weird!.isFinite, isTrue);
    });

    test('偏差描述文案', () {
      expect(ApparentTemperature.describe(20.4, 20.0), contains('接近'));
      expect(ApparentTemperature.describe(15.0, 20.0), contains('低'));
      expect(ApparentTemperature.describe(25.0, 20.0), contains('高'));
    });
  });
}
