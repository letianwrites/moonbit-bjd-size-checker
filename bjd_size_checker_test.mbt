///|
test "大特六30cm适配" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 14.5,
    waist_cm: 11.0,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 30.0,
    chest_cm: 16.0,
    waist_cm: 12.0,
    kind: @bjd_size_checker.parse_kind("大特六 30cm 日月岛衬衫"),
  }
  let v = @bjd_size_checker.check(body, garment)
  assert_true(v.fits)
  assert_true(v.score >= 90)
}

///|
test "小特六不适配" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 14.5,
    waist_cm: 11.0,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 26.0,
    chest_cm: 13.0,
    waist_cm: 10.0,
    kind: @bjd_size_checker.parse_kind("小特六娃衣"),
  }
  let v = @bjd_size_checker.check(body, garment)
  assert_false(v.fits)
}

///|
test "只写特六需确认且胸围紧不适配" {
  assert_true(
    @bjd_size_checker.parse_kind("特六通用") ==
    @bjd_size_checker.Special6Unspecified,
  )
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 30.0,
    chest_cm: 15.2,
    waist_cm: 12.0,
    kind: @bjd_size_checker.Special6Unspecified,
  }
  assert_false(@bjd_size_checker.check(body, garment).fits)
}
