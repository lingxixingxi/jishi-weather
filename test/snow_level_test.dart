// 雨雪分级与雪天判定 —— 2026-12-12 补全「下雪」这条链路时立的测试
//
// 背景：原来整条判定链里没有「雪」——
//   · DailyWeather.dailyLevelOf 只会返回「小雨/中雨/大雨/暴雨」
//   · 单源解析里 precipitationType 写死成「雨」
// 于是冬天的雪天全显示成「小雨」。这组测试把新加的两处判定钉住。

import 'package:flutter_test/flutter_test.dart';
import 'package:jishiweather/models/hourly_weather.dart';
import 'package:jishiweather/services/open_meteo.dart';

void main() {
  group('日降雪分级（GB/T 28592）', () {
    test('界限逐档', () {
      expect(DailyWeather.dailySnowLevelOf(0), '无雪');
      expect(DailyWeather.dailySnowLevelOf(0.05), '无雪');
      expect(DailyWeather.dailySnowLevelOf(0.1), '小雪');
      expect(DailyWeather.dailySnowLevelOf(2.4), '小雪');
      expect(DailyWeather.dailySnowLevelOf(2.5), '中雪');
      expect(DailyWeather.dailySnowLevelOf(5), '大雪');
      expect(DailyWeather.dailySnowLevelOf(10), '暴雪');
      expect(DailyWeather.dailySnowLevelOf(20), '大暴雪');
      expect(DailyWeather.dailySnowLevelOf(30), '特大暴雪');
    });

    test('同样的量，雨与雪走不同分级', () {
      // 6mm 降水：按雨是「小雨」，按雪是「大雪」—— 界限本就不一样
      expect(DailyWeather.dailyLevelOf(6), '小雨');
      expect(DailyWeather.dailySnowLevelOf(6), '大雪');
    });

    test('null 按 0 处理，不抛异常', () {
      expect(DailyWeather.dailySnowLevelOf(null), '无雪');
      expect(DailyWeather.dailyLevelOf(null), '无雨');
    });
  });

  group('MultiModelHourly.isSnowy', () {
    MultiModelHourly build({
      List<ModelForecast>? sources,
      double? snowfall,
      double? precip,
      double? temp,
      int? code,
    }) =>
        MultiModelHourly(
          place: 't',
          lat: 32,
          lon: 118,
          time: DateTime(2026, 12, 12, 12),
          sources: sources ??
              [
                ModelForecast(
                  model: 'ecmwf_ifs',
                  displayName: 'ECMWF',
                  temperature: temp ?? 5,
                  precipitation: precip ?? 0,
                  snowfall: snowfall,
                  weatherCode: code,
                ),
              ],
        );

    test('有降雪量 → 判为雪（最可靠的一条）', () {
      expect(build(snowfall: 0.5, precip: 0.5, temp: 2).isSnowy, isTrue);
    });

    test('天气码过半是雪码 → 判为雪', () {
      const snowCodes = [71, 73, 75];
      final sources = [
        for (final c in snowCodes)
          ModelForecast(model: 'm$c', displayName: 'm$c', temperature: 3, precipitation: 1, weatherCode: c),
      ];
      expect(build(sources: sources, precip: 1, temp: 3).isSnowy, isTrue);
    });

    test('零下且有降水 → 兜底判为雪', () {
      expect(build(precip: 1, temp: -3, code: 3).isSnowy, isTrue);
    });

    test('晴天下无降水 → 不是雪天', () {
      expect(build(precip: 0, temp: 8, code: 1).isSnowy, isFalse);
    });

    test('夏天下大雨（无雪码、气温高）→ 不是雪天', () {
      expect(build(precip: 12, temp: 26, code: 63).isSnowy, isFalse);
    });
  });
}
