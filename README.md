# BJD 娃衣尺寸适配检查工具（MoonBit）

[![CI](https://github.com/letianwrites/moonbit-bjd-size-checker/actions/workflows/ci.yml/badge.svg)](https://github.com/letianwrites/moonbit-bjd-size-checker/actions/workflows/ci.yml)

为 30cm 左右大特六壮男体（如日月岛 30）检查娃衣是否适配，避免误买小特六。
项目以 MoonBit 为主要实现语言，核心逻辑、测试与命令行示例均为 MoonBit。

## 功能

- 输入娃体身高、胸围、腰围（cm）
- 输入娃衣标注身高、成衣胸围、腰围和特六类型
- 从标题文字识别：大特六 / 30cm / 30厘米 / 卡俄斯 / 日月岛 / 雏菊特六、小特六、只写特六
- 输出是否适配、0–100 参考分和逐条原因（身高差、胸围余量、腰围余量）
- 拦截漏填、负数、误填毫米等无效尺寸

## 安装

需要 MoonBit 工具链，`moonc` 版本不低于 `1.0.0-rc3`
（安装见 <https://www.moonbitlang.com/download/>）。验证版本：

```bash
moon version --all
```

从源码运行：

```bash
git clone https://github.com/letianwrites/moonbit-bjd-size-checker.git
cd moonbit-bjd-size-checker
moon check --deny-warn
moon build
moon test --target all
moon run cmd/main
```

作为依赖使用（发布到 mooncakes.io 后）：

```bash
moon add letianwrites/bjd_size_checker
```

## 项目结构

```text
bjd_size_checker.mbt       核心库：parse_kind / check / verdict_text
bjd_size_checker_test.mbt  黑盒测试（14 个，覆盖核心判定路径）
cmd/main/main.mbt          可运行示例（适配 / 需确认 / 不适配三案例）
.github/workflows/ci.yml   CI：check、fmt、build、test、运行示例
```

## 快速运行

```bash
moon check
moon test
moon run cmd/main
```

示例输出（第一案例）：

```text
== 大特六衬衫（适配） ==
适配（参考分 100）
- 标注为大特六/30cm类，类型匹配
- 身高标注接近娃体
- 胸围余量合适
- 腰围余量合适
```

## API 示例

```moonbit
// 娃体为日月岛30真实数据：身高30.5 胸围16.6 腰围10.5 肩宽8.7cm
let body : Body = { height_cm: 30.5, chest_cm: 16.6, waist_cm: 10.5 }
let garment : Garment = {
  label_height_cm: 30.0,
  chest_cm: 18.1,
  waist_cm: 11.5,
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

## 评分依据（为什么这样扣分）

参考分不是拍脑袋的固定扣分，而是**连续扣分**：偏差越大扣得越多，
0.01cm 的差异不会造成分数跳变。每个维度封顶，避免单一问题打穿总分。

**余量定义**：余量 = 成衣内围 − 娃体围度。余量为负意味着成衣比娃体还小，
无弹面料物理上扣不上；余量太小则扣子受力、接缝被撑开。

| 维度 | 舒适区间（不扣分） | 偏紧/偏松（线性扣分） | 判不适配 | 封顶 |
| --- | --- | --- | --- | --- |
| 身高差 | ≤1cm（标注误差） | 1–2cm 扣 0–12 分 | >2cm，每多 1cm 再扣 23 分 | 35 |
| 胸围余量 | 1.0–4.0cm | 0.5–1.0cm 扣 8–0 分；>4cm 每多 1cm 扣 6 分 | <0.5cm，每少 0.1cm 再扣约 5.4 分（余量 0 时扣 35） | 45 |
| 腰围余量 | 0.8–3.5cm | 0.3–0.8cm 扣 6–0 分；>3.5cm 每多 1cm 扣 6 分 | <0.3cm，每少 0.1cm 再扣 8 分（余量 0 时扣 30） | 40 |

阈值来源：0.5cm 胸围 / 0.3cm 腰围是无弹娃衣扣合的最低余量
（缝份厚度 + 扣子/魔术贴受力 + 穿脱操作空间）；低于此值试穿表现为
扣不上或强行扣上后接缝张开。1.0cm / 0.8cm 以上为日常穿脱舒适余量。
类型分（小特六 −60、只写特六 −25、未识别 −35）反映的是**信息风险**：
标注越不明确，买错概率越高，与尺寸分独立计算。

## 试穿案例对照（娃体真实数据，娃衣示例尺寸）

娃体为真实数据：日月岛 30，身高 30.5 / 胸围 16.6 / 腰围 10.5 / 肩宽 8.7cm。
下表娃衣尺寸为示例尺寸（非真实商品/试穿记录），用于说明余量与判定对应关系。

| 案例 | 娃衣标注 | 胸围余量 | 腰围余量 | 工具判定 | 实际试穿预期 |
| --- | --- | --- | --- | --- | --- |
| A 大特六衬衫 | 30cm，胸 18.1 腰 11.5 | +1.5 | +1.0 | 适配 100 分 | 扣合顺畅，版型合身 |
| B 只写特六上衣 | 30cm，胸 17.3 腰 11.5 | +0.7 | +1.0 | 适配但扣分，提示确认 | 能扣上但胸口偏紧，需问卖家 |
| C 胸围贴身款 | 30cm，胸 16.7 腰 11.3 | +0.1 | +0.8 | 不适配 | 卡胸，扣子扣不上 |
| D 小特六套装 | 26cm，胸 15.1 腰 9.5 | −1.5 | −1.0 | 不适配 | 整体小一号，穿不上 |
| E 宽松卫衣 | 30cm，胸 21.1 腰 13.5 | +4.5 | +3.0 | 适配，提示偏松 | 能穿，oversize 效果 |

> 说明：娃体数据真实，娃衣为依据余量规则构造的示例尺寸，用于说明分数与
> 试穿预期的对应关系；真实购买仍建议向卖家确认肩宽（本娃体 8.7cm）、袖长与面料弹性。

## 注意事项

- 所有尺寸单位均为厘米。
- 娃衣胸围和腰围应填成衣内围，或商品标注的适用围度。
- 工具是购买前筛查，不替代向卖家确认肩宽、袖长、裤长和面料弹性。

## License

MIT
