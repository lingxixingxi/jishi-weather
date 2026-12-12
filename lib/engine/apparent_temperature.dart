import 'dart:math' as math;

/// 体感温度（Apparent Temperature）
///
/// ## 用哪个公式
///
/// 采用**澳大利亚气象局（BOM）+ Steadman (1994)** 的无辐射版本：
///
/// ```
/// AT = Ta + 0.33·e − 0.70·ws − 4.00
/// e  = rh/100 × 6.105 × exp(17.27·Ta / (237.7 + Ta))
/// ```
///
/// - `Ta` 干球温度 °C
/// - `e`  水汽压 hPa
/// - `ws` 10 米高度风速 **m/s**
/// - `rh` 相对湿度 %
///
/// 选它的理由：
/// 1. **一条公式覆盖全温区**，不需要像美式 NDFD 那样在
///    「风速 < 50°F 用风寒 / > 80°F 用热指数 / 中间用气温」之间分段切换，
///    因而不会在 26°C→28°C 这种边界上出现体感**跳变**；
/// 2. 只需要温度、湿度、风速三项 —— 本项目三个都现成（多源均值）；
/// 3. 有权威出处且可手算复核。
///
/// ## 为什么不用带辐射的版本
///
/// BOM 的完整版还要加一项 `0.70·q/(va+10)`（q = 人体净吸收辐射 W/m²）。
/// 项目里只有 `shortwave_radiation`（水平面短波辐射），**不是**人体净吸收，
/// 拿它硬套只会引入一个看着精确、实则拍脑袋的修正项。宁可少一项。
///
/// ## 适用范围
///
/// 模型描述的是「**阴凉处、穿短袖短裤、步行**的成年人」。
/// 直晒、大风、极端湿度下会有偏差 —— 这是所有体感公式的共性，不是本实现的缺陷。
class ApparentTemperature {
  ApparentTemperature._();

  /// 计算体感温度 °C
  ///
  /// - [temperature] 气温 °C（必填；为 null 时返回 null）
  /// - [humidity] 相对湿度 %，缺省按 50% 计
  /// - [windSpeedKmh] 风速 km/h（项目内 Open-Meteo / 和风都是 km/h），缺省按 0 计
  ///
  /// 输入会被夹到合理区间：湿度 1~100%，风速 0~216 km/h（60 m/s）。
  /// 缺失的输入不会让结果崩掉，只会退化成「不考虑该因素」。
  static double? calculate({
    double? temperature,
    double? humidity,
    double? windSpeedKmh,
  }) {
    if (temperature == null) return null;

    final ta = temperature;
    final rh = (humidity ?? 50.0).clamp(1.0, 100.0);
    final ws = ((windSpeedKmh ?? 0.0) / 3.6).clamp(0.0, 60.0); // km/h → m/s

    // 水汽压（hPa）：Magnus 型饱和水汽压 × 相对湿度
    final e = rh / 100.0 * 6.105 * math.exp(17.27 * ta / (237.7 + ta));

    return ta + 0.33 * e - 0.70 * ws - 4.00;
  }

  /// 体感与气温的偏差描述 —— 供 UI 显示「比实际低 3°」这类说明
  static String describe(double apparent, double actual) {
    final d = apparent - actual;
    if (d.abs() < 1.0) return '与气温接近';
    return d > 0 ? '比气温高 ${d.toStringAsFixed(0)}°' : '比气温低 ${(-d).toStringAsFixed(0)}°';
  }
}
