///|
/// BJD 娃衣尺寸适配检查：重点判断 30cm 左右大特六壮男体能否穿。
/// 所有尺寸单位均为厘米；娃衣胸围/腰围指成衣内围（或标注适用围度）。

///|
#derive(Eq, Debug)
pub(all) enum SizeKind {
  LargeSpecial6
  SmallSpecial6
  Special6Unspecified
  Other(String)
}

///|
#derive(Eq, Debug)
pub(all) struct Body {
  height_cm : Double
  chest_cm : Double
  waist_cm : Double
}

///|
#derive(Eq, Debug)
pub(all) struct Garment {
  label_height_cm : Double
  chest_cm : Double
  waist_cm : Double
  kind : SizeKind
}

///|
#derive(Eq, Debug)
pub(all) struct Verdict {
  fits : Bool
  score : Int32
  reasons : Array[String]
}

///|
fn abs_double(x : Double) -> Double {
  if x < 0.0 {
    -x
  } else {
    x
  }
}

///|
/// 从商品标题/详情文字识别特六类型。大特六关键词优先于泛称“特六”。
pub fn parse_kind(text : String) -> SizeKind {
  if text.contains("小特六") {
    SmallSpecial6
  } else if text.contains("大特六") ||
    text.contains("30cm") ||
    text.contains("30CM") ||
    text.contains("30 cm") ||
    text.contains("30 CM") ||
    text.contains("30厘米") ||
    text.contains("大特6") ||
    text.contains("卡俄斯") ||
    text.contains("日月岛") ||
    text.contains("雏菊特六") {
    LargeSpecial6
  } else if text.contains("特六") {
    Special6Unspecified
  } else {
    Other(text)
  }
}

///|
/// 判断娃衣是否适配。fits=false 表示明确不建议买；score 为 0..100 参考分。
pub fn check(body : Body, garment : Garment) -> Verdict {
  let values = [
    body.height_cm,
    body.chest_cm,
    body.waist_cm,
    garment.label_height_cm,
    garment.chest_cm,
    garment.waist_cm,
  ]
  for value in values {
    // NaN 与自身不相等；非正数和异常大数值通常是漏填或单位填错。
    if value != value || value <= 0.0 || value > 100.0 {
      return {
        fits: false,
        score: 0,
        reasons: [
          "尺寸必须是0到100cm之间的有效数值，请检查是否漏填或误填毫米",
        ],
      }
    }
  }
  let reasons : Array[String] = []
  let mut score = 100
  let mut fits = true

  match garment.kind {
    SmallSpecial6 => {
      fits = false
      score -= 60
      reasons.push(
        "标注为小特六，通常小于30cm大特六壮男体，穿不上",
      )
    }
    LargeSpecial6 => reasons.push("标注为大特六/30cm类，类型匹配")
    Special6Unspecified => {
      score -= 25
      reasons.push(
        "只写特六未分大小，需向卖家确认是否支持30cm大特六",
      )
    }
    Other(_) => {
      score -= 35
      reasons.push("未识别到特六标注，需核对详情尺寸")
    }
  }

  let height_diff = abs_double(garment.label_height_cm - body.height_cm)
  if height_diff > 2.0 {
    fits = false
    score -= 35
    reasons.push(
      "标注身高与娃体相差超过2cm，衣长/裤长大概率不合",
    )
  } else if height_diff > 1.0 {
    score -= 12
    reasons.push("标注身高与娃体相差1-2cm，注意衣长")
  } else {
    reasons.push("身高标注接近娃体")
  }

  let chest_ease = garment.chest_cm - body.chest_cm
  if chest_ease < 0.5 {
    fits = false
    score -= 35
    reasons.push(
      "成衣胸围余量不足0.5cm，壮男体容易卡胸/扣不上",
    )
  } else if chest_ease > 4.0 {
    score -= 10
    reasons.push("胸围余量超过4cm，会偏宽松")
  } else {
    reasons.push("胸围余量合适")
  }

  let waist_ease = garment.waist_cm - body.waist_cm
  if waist_ease < 0.3 {
    fits = false
    score -= 30
    reasons.push("成衣腰围余量不足0.3cm，裤腰/裙腰容易扣不上")
  } else if waist_ease > 3.5 {
    score -= 8
    reasons.push("腰围余量超过3.5cm，会偏松")
  } else {
    reasons.push("腰围余量合适")
  }

  if score < 0 {
    score = 0
  }
  { fits, score, reasons, }
}

///|
pub fn verdict_text(v : Verdict) -> String {
  let head = if v.fits {
    "适配（参考分 \{v.score}）"
  } else {
    "不适配（参考分 \{v.score}）"
  }
  let mut out = head
  for r in v.reasons {
    out = out + "\n- " + r
  }
  out
}
