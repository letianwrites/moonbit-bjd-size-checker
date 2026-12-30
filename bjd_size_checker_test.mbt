///|
test "大特六30cm适配" {
  // 娃体真实数据：日月岛30 身高30.5 胸围16.6 腰围10.5 肩宽8.7cm；娃衣为示例尺寸
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 30.0,
    chest_cm: 18.1,
    waist_cm: 11.5,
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
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 26.0,
    chest_cm: 15.1,
    waist_cm: 9.5,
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

///|
test "关键词变体识别" {
  for text in ["30CM娃衣", "30厘米大特6", "卡俄斯体", "雏菊特六"] {
    assert_true(
      @bjd_size_checker.parse_kind(text) == @bjd_size_checker.LargeSpecial6,
    )
  }
  assert_true(
    @bjd_size_checker.parse_kind("四分娃衣") ==
    @bjd_size_checker.Other("四分娃衣"),
  )
}

///|
test "小特六关键词优先于大特六" {
  assert_true(
    @bjd_size_checker.parse_kind("小特六不是大特六30cm") ==
    @bjd_size_checker.SmallSpecial6,
  )
}

///|
test "阈值边界刚好适配" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 32.0,
    chest_cm: 15.5,
    waist_cm: 11.3,
    kind: @bjd_size_checker.LargeSpecial6,
  }
  let v = @bjd_size_checker.check(body, garment)
  assert_true(v.fits)
  assert_true(v.score == 74)
}

///|
test "身高差刚超过阈值不适配" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 32.01,
    chest_cm: 16.0,
    waist_cm: 12.0,
    kind: @bjd_size_checker.LargeSpecial6,
  }
  assert_false(@bjd_size_checker.check(body, garment).fits)
}

///|
test "宽松只扣分不判死" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 14.0,
    waist_cm: 10.0,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 30.0,
    chest_cm: 19.0,
    waist_cm: 14.0,
    kind: @bjd_size_checker.LargeSpecial6,
  }
  let v = @bjd_size_checker.check(body, garment)
  assert_true(v.fits)
  assert_true(v.score == 91)
}

///|
test "只写特六尺寸合适仍需确认" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 30.0,
    chest_cm: 18.1,
    waist_cm: 11.5,
    kind: @bjd_size_checker.Special6Unspecified,
  }
  let v = @bjd_size_checker.check(body, garment)
  assert_true(v.fits)
  assert_true(v.score == 75)
  assert_true(@bjd_size_checker.verdict_text(v).contains("向卖家确认"))
}

///|
test "无效尺寸直接拒绝" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  for bad_height in [0.0, -30.0, 300.0] {
    let garment : @bjd_size_checker.Garment = {
      label_height_cm: bad_height,
      chest_cm: 16.0,
      waist_cm: 12.0,
      kind: @bjd_size_checker.LargeSpecial6,
    }
    let v = @bjd_size_checker.check(body, garment)
    assert_false(v.fits)
    assert_true(v.score == 0)
  }
}

///|
test "连续扣分随余量单调变化" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  let mk = fn(chest : Double) {
    @bjd_size_checker.check(body, {
      label_height_cm: 30.0,
      chest_cm: chest,
      waist_cm: 12.0,
      kind: @bjd_size_checker.LargeSpecial6,
    }).score
  }
  // 胸围余量 1.0 / 0.5 / 0 / -0.5cm，分数应严格递减、无一刀切跳变
  assert_true(mk(16.0) == 100)
  assert_true(mk(15.5) == 92)
  assert_true(mk(15.0) == 65)
  assert_true(mk(14.5) < mk(15.0))
}

///|
test "腰围余量不足不适配" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let v = @bjd_size_checker.check(body, {
    label_height_cm: 30.0,
    chest_cm: 18.1,
    waist_cm: 10.6,
    kind: @bjd_size_checker.LargeSpecial6,
  })
  assert_false(v.fits)
  assert_true(@bjd_size_checker.verdict_text(v).contains("腰围余量不足"))
}

///|
test "未识别标注扣分并提示核对" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let v = @bjd_size_checker.check(body, {
    label_height_cm: 30.0,
    chest_cm: 18.1,
    waist_cm: 11.5,
    kind: @bjd_size_checker.parse_kind("四分娃衣"),
  })
  assert_true(v.fits)
  assert_true(v.score == 65)
  assert_true(
    @bjd_size_checker.verdict_text(v).contains("未识别到特六标注"),
  )
}

///|
test "verdict_text 适配与不适配标题" {
  let ok : @bjd_size_checker.Verdict = {
    fits: true,
    score: 100,
    reasons: ["胸围余量合适"],
  }
  let bad : @bjd_size_checker.Verdict = {
    fits: false,
    score: 0,
    reasons: ["尺寸无效"],
  }
  assert_true(
    @bjd_size_checker.verdict_text(ok).contains("适配（参考分 100）"),
  )
  assert_true(
    @bjd_size_checker.verdict_text(bad).contains("不适配（参考分 0）"),
  )
}
