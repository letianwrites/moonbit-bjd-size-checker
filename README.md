# BJD 娃衣尺寸适配检查工具（MoonBit）

为 30cm 左右大特六壮男体（如日月岛 30）检查娃衣是否适配，避免误买小特六。

## 功能

- 输入娃体身高、胸围、腰围（cm）
- 输入娃衣标注身高、成衣胸围、腰围和特六类型
- 从标题文字识别：大特六 / 30cm / 30厘米 / 卡俄斯 / 日月岛 / 雏菊特六、小特六、只写特六
- 输出是否适配、0–100 参考分和逐条原因（身高差、胸围余量、腰围余量）
- 拦截漏填、负数、误填毫米等无效尺寸

## 快速运行

```bash
moon check
moon test
moon run cmd/main
```

示例输出：

```text
适配（参考分 100）
- 标注为大特六/30cm类，类型匹配
- 身高标注接近娃体
- 胸围余量合适
- 腰围余量合适
```

## API 示例

```moonbit
let body : Body = { height_cm: 30.5, chest_cm: 14.5, waist_cm: 11.0 }
let garment : Garment = {
  label_height_cm: 30.0,
  chest_cm: 16.0,
  waist_cm: 12.0,
  kind: parse_kind("大特六 30cm 日月岛衬衫"),
}
let verdict = check(body, garment)
println(verdict_text(verdict))
```

也可以先只看标题类型：

```moonbit
parse_kind("小特六娃衣") // SmallSpecial6
parse_kind("特六通用")   // Special6Unspecified：需向卖家确认
parse_kind("四分娃衣")   // Other("四分娃衣")
```

## 判定规则

| 情况 | 结果 |
| --- | --- |
| 小特六 | 明确不适配大特六壮男体 |
| 只写“特六” | 尺寸合适时可适配，但扣 25 分并提示向卖家确认 30cm |
| 身高差 > 2cm | 不适配 |
| 胸围余量 < 0.5cm | 不适配，容易卡胸或扣不上 |
| 腰围余量 < 0.3cm | 不适配，裤腰或裙腰容易扣不上 |
| 胸围余量 > 4cm / 腰围余量 > 3.5cm | 仍可穿，只提示偏松 |
| 任一尺寸 ≤ 0、> 100cm 或为 NaN | 输入无效，参考分 0 |

阈值本身按“刚好可接受”处理：身高差正好 2cm、胸围余量正好 0.5cm、腰围余量正好 0.3cm 时不会被判死。

## 注意事项

- 所有尺寸单位均为厘米。
- 娃衣胸围和腰围应填成衣内围，或商品标注的适用围度。
- 工具是购买前筛查，不替代向卖家确认肩宽、袖长、裤长和面料弹性。

## License

MIT
