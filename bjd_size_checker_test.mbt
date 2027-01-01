///|
test "大特六30cm适配" {
  // 娃体真实数据：日月岛30 身高30.5 胸围16.6 腰围10.5 肩宽8.7cm；娃衣尺寸见真实案例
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
    @bjd_size_checker.verdict_text(ok).contains(
      "适配（尺寸余量指数 100）",
    ),
  )
  assert_true(
    @bjd_size_checker.verdict_text(bad).contains(
      "不适配（尺寸余量指数 0）",
    ),
  )
}

///|
test "真实案例睡衣大四打版宽松" {
  // 大四小狼体打版睡衣，平铺胸宽11.2cm换算胸围22.4cm，实际很宽松
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let chest = @bjd_size_checker.circumference_from_flat_width(11.2)
  assert_true(chest > 22.39 && chest < 22.41)
  let v = @bjd_size_checker.check_with_fabric(
    body,
    {
      label_height_cm: 42.0,
      chest_cm: chest,
      waist_cm: @bjd_size_checker.circumference_from_flat_width(6.0),
      kind: @bjd_size_checker.Other("大四"),
    },
    @bjd_size_checker.SlightStretch,
  )
  assert_true(@bjd_size_checker.verdict_text(v).contains("偏宽松"))
}

///|
test "真实案例特六裤腰合身" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let v = @bjd_size_checker.check(body, {
    label_height_cm: 30.0,
    chest_cm: 18.1,
    waist_cm: 12.5,
    kind: @bjd_size_checker.LargeSpecial6,
  })
  assert_true(v.fits)
  assert_true(@bjd_size_checker.verdict_text(v).contains("腰围余量合适"))
}

///|
test "真实案例针织背心负余量合身" {
  // 6分针织背心卖家标注胸围16cm，娃体16.6cm，实际合身可内搭衬衫
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let garment : @bjd_size_checker.Garment = {
    label_height_cm: 30.0,
    chest_cm: 16.0,
    waist_cm: 11.5,
    kind: @bjd_size_checker.Other("6分"),
  }
  assert_false(@bjd_size_checker.check(body, garment).fits)
  assert_true(
    @bjd_size_checker.check_with_fabric(
      body,
      garment,
      @bjd_size_checker.KnitStretch,
    ).fits,
  )
}

///|
test "真实案例女仆装普六无法合拢" {
  // 卖家标注适用普体胸围11cm腰围10cm，实际后背无法拉上
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let v = @bjd_size_checker.check(body, {
    label_height_cm: 30.0,
    chest_cm: 11.0,
    waist_cm: 10.0,
    kind: @bjd_size_checker.Other("普六"),
  })
  assert_false(v.fits)
  assert_true(@bjd_size_checker.verdict_text(v).contains("胸围余量不足"))
}

///|
test "标注口径统一换算" {
  assert_true(
    @bjd_size_checker.normalize_circumference(11.2, @bjd_size_checker.FlatWidth) >
    22.39,
  )
  assert_true(
    @bjd_size_checker.normalize_circumference(
      16.0,
      @bjd_size_checker.GarmentCircumference,
    ) ==
    16.0,
  )
  assert_true(
    @bjd_size_checker.normalize_circumference(
      11.0,
      @bjd_size_checker.ApplicableBody,
    ) ==
    11.0,
  )
}

///|
test "真实案例四分毛衣开衫宽松叠穿" {
  // 平铺胸宽12.2腰宽10.3，扣子全扣仍留空，可内搭毛衣加衬衫，肩塌
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let v = @bjd_size_checker.check_with_fabric(
    body,
    {
      label_height_cm: 40.0,
      chest_cm: @bjd_size_checker.circumference_from_flat_width(12.2),
      waist_cm: @bjd_size_checker.circumference_from_flat_width(10.3),
      kind: @bjd_size_checker.Other("四分"),
    },
    @bjd_size_checker.KnitStretch,
  )
  assert_false(v.fits)
  assert_true(@bjd_size_checker.verdict_text(v).contains("偏宽松"))
}

///|
test "真实案例SEN衬衫L码无弹合身" {
  // 平铺胸宽约8.6cm换算胸围17.2cm，余量+0.6cm，扣上不紧肩线正
  let body : @bjd_size_checker.Body = {
    height_cm: 30.5,
    chest_cm: 16.6,
    waist_cm: 10.5,
  }
  let v = @bjd_size_checker.check(body, {
    label_height_cm: 30.0,
    chest_cm: @bjd_size_checker.circumference_from_flat_width(8.6),
    waist_cm: @bjd_size_checker.circumference_from_flat_width(8.0),
    kind: @bjd_size_checker.LargeSpecial6,
  })
  assert_true(v.fits)
}

///|
test "袖长SEN基准合身" {
  // SEN衬衫L袖长11.3cm袖口刚好到腕，为合身基准
  let v = @bjd_size_checker.check_sleeve_length(11.3, 11.3)
  assert_true(v.fits)
  assert_true(v.score == 100)
  assert_true(@bjd_size_checker.check_sleeve_length(11.3, 11.7).score == 100)
}

///|
test "袖长偏短偏长分级" {
  let short = @bjd_size_checker.check_sleeve_length(11.3, 10.3)
  assert_true(short.fits)
  assert_true(short.score < 100)
  assert_false(@bjd_size_checker.check_sleeve_length(11.3, 9.5).fits)
  let long = @bjd_size_checker.check_sleeve_length(11.3, 12.8)
  assert_true(long.fits)
  assert_true(@bjd_size_checker.verdict_text(long).contains("可挽起"))
  assert_true(
    @bjd_size_checker.check_sleeve_length(11.3, 14.5).score < long.score,
  )
  assert_false(@bjd_size_checker.check_sleeve_length(11.3, 0.0).fits)
}

///|
test "肩宽判断与针织例外" {
  // 娃体肩宽8.7cm；针织背心卖家肩宽6.5cm无袖合身，不套无弹阈值
  assert_true(
    @bjd_size_checker.check_shoulder_width(8.7, 9.2, @bjd_size_checker.Woven).score ==
    100,
  )
  assert_false(
    @bjd_size_checker.check_shoulder_width(8.7, 7.5, @bjd_size_checker.Woven).fits,
  )
  assert_true(
    @bjd_size_checker.check_shoulder_width(
      8.7,
      6.5,
      @bjd_size_checker.KnitStretch,
    ).fits,
  )
  assert_true(
    @bjd_size_checker.check_shoulder_width(8.7, 11.5, @bjd_size_checker.Woven).score <
    100,
  )
}

///|
test "边界胸围余量恰0.5与刚低于" {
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
    })
  }
  assert_true(mk(15.5).fits)
  assert_false(mk(15.49).fits)
}

///|
test "边界腰围余量恰0.3与刚低于" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  let mk = fn(waist : Double) {
    @bjd_size_checker.check(body, {
      label_height_cm: 30.0,
      chest_cm: 16.0,
      waist_cm: waist,
      kind: @bjd_size_checker.LargeSpecial6,
    })
  }
  assert_true(mk(11.3).fits)
  assert_false(mk(11.29).fits)
}

///|
test "边界袖长短恰1.5与刚超过" {
  assert_true(@bjd_size_checker.check_sleeve_length(11.3, 9.8).fits)
  assert_false(@bjd_size_checker.check_sleeve_length(11.3, 9.79).fits)
  assert_true(@bjd_size_checker.check_sleeve_length(11.3, 10.8).score == 100)
  assert_true(@bjd_size_checker.check_sleeve_length(11.3, 11.8).score == 100)
}

///|
test "边界肩宽窄恰0.5与刚超过" {
  assert_true(
    @bjd_size_checker.check_shoulder_width(8.7, 8.2, @bjd_size_checker.Woven).fits,
  )
  assert_false(
    @bjd_size_checker.check_shoulder_width(8.7, 8.19, @bjd_size_checker.Woven).fits,
  )
  assert_true(
    @bjd_size_checker.check_shoulder_width(
      8.7,
      8.19,
      @bjd_size_checker.KnitStretch,
    ).fits,
  )
}

///|
test "边界针织胸围余量恰-1.0与刚低于" {
  let body : @bjd_size_checker.Body = {
    height_cm: 30.0,
    chest_cm: 15.0,
    waist_cm: 11.0,
  }
  let mk = fn(chest : Double) {
    @bjd_size_checker.check_with_fabric(
      body,
      {
        label_height_cm: 30.0,
        chest_cm: chest,
        waist_cm: 12.0,
        kind: @bjd_size_checker.LargeSpecial6,
      },
      @bjd_size_checker.KnitStretch,
    )
  }
  assert_true(mk(14.0).fits)
  assert_false(mk(13.99).fits)
}
