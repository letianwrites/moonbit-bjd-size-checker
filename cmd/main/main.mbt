///|
fn main {
  let body : @lib.Body = { height_cm: 30.5, chest_cm: 14.5, waist_cm: 11.0, }
  let garment : @lib.Garment = {
    label_height_cm: 30.0,
    chest_cm: 16.0,
    waist_cm: 12.0,
    kind: @lib.parse_kind("大特六 30cm 日月岛衬衫"),
  }
  println(@lib.verdict_text(@lib.check(body, garment)))
}
