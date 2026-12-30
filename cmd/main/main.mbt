///|
fn show(title : String, body : @lib.Body, garment : @lib.Garment) -> Unit {
  println("== \{title} ==")
  println(@lib.verdict_text(@lib.check(body, garment)))
  println("")
}

///|
fn main {
  // 娃体真实数据：日月岛30 身高30.5 胸围16.6 腰围10.5 肩宽8.7cm
  // 以下娃衣尺寸为示例尺寸，非真实商品记录。
  let body : @lib.Body = { height_cm: 30.5, chest_cm: 16.6, waist_cm: 10.5, }
  show("大特六衬衫（适配）", body, {
    label_height_cm: 30.0,
    chest_cm: 18.1,
    waist_cm: 11.5,
    kind: @lib.parse_kind("大特六 30cm 日月岛衬衫"),
  })
  show("只写特六上衣（需向卖家确认）", body, {
    label_height_cm: 30.0,
    chest_cm: 17.3,
    waist_cm: 11.5,
    kind: @lib.parse_kind("特六通用上衣"),
  })
  show("小特六套装（不适配）", body, {
    label_height_cm: 26.0,
    chest_cm: 15.1,
    waist_cm: 9.5,
    kind: @lib.parse_kind("小特六套装"),
  })
}
