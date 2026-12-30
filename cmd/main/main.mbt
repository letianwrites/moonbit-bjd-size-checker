///|
fn show(title : String, verdict : @lib.Verdict) -> Unit {
  println("== \{title} ==")
  println(@lib.verdict_text(verdict))
  println("")
}

///|
fn main {
  // 娃体真实数据：日月岛30 身高30.5 胸围16.6 腰围10.5 肩宽8.7cm
  // 以下为真实衣物案例，完整记录见 VALIDATION.md。
  let body : @lib.Body = { height_cm: 30.5, chest_cm: 16.6, waist_cm: 10.5, }
  show(
    "针织背心6分（真实案例：合身可内搭）",
    @lib.check_with_fabric(
      body,
      {
        label_height_cm: 30.0,
        chest_cm: 16.0,
        waist_cm: 11.5,
        kind: @lib.Other("6分"),
      },
      @lib.KnitStretch,
    ),
  )
  show(
    "女仆装普六（真实案例：后背无法合拢）",
    @lib.check(body, {
      label_height_cm: 30.0,
      chest_cm: 11.0,
      waist_cm: 10.0,
      kind: @lib.Other("普六"),
    }),
  )
  show(
    "睡衣大四小狼体打版（真实案例：明显宽松）",
    @lib.check_with_fabric(
      body,
      {
        label_height_cm: 42.0,
        chest_cm: @lib.circumference_from_flat_width(11.2),
        waist_cm: @lib.circumference_from_flat_width(6.0),
        kind: @lib.Other("大四"),
      },
      @lib.SlightStretch,
    ),
  )
}
