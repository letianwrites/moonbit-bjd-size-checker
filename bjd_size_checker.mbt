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
/// 面料弹性：决定负余量或小余量时是否仍可贴身穿。
/// Woven 无弹，SlightStretch 微弹/松紧带，KnitStretch 针织高弹。
#derive(Eq, Debug)
pub(all) enum Fabric {
  Woven
  SlightStretch
  KnitStretch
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
/// 连续扣分：把非负 Double 扣分四舍五入为整数，并封顶。
/// 封顶避免单一维度把总分打穿；四舍五入避免 0.01cm 差异造成跳变。
fn deduction(points : Double, cap : Int32) -> Int32 {
  let rounded = (points + 0.5).to_int()
  if rounded > cap {
    cap
  } else if rounded < 0 {
    0
  } else {
    rounded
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

///|
/// 平铺宽度换算围度：成衣平铺量得的单面宽度乘 2。
/// 存在缝份与手工测量误差，卖家标注为围度时不要重复乘 2。
pub fn circumference_from_flat_width(flat_width_cm : Double) -> Double {
  flat_width_cm * 2.0
}

///|
/// 判断娃衣是否适配（默认无弹面料）。fits=false 表示明确不建议买；
/// score 为 0..100 尺寸余量指数。
pub fn check(body : Body, garment : Garment) -> Verdict {
  check_with_fabric(body, garment, Woven)
}

///|
/// 带面料弹性的适配判断。真实案例依据见 VALIDATION.md：
/// 针织背心胸围余量 -0.6cm 仍合身可内搭，说明针织不能套用无弹阈值；
/// 女仆装普六适用胸围 11cm 对娃体 16.6cm 则任何弹性都无法合拢。
pub fn check_with_fabric(
  body : Body,
  garment : Garment,
  fabric : Fabric,
) -> Verdict {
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

  // 身高：1cm 内视为标注误差不扣分；1-2cm 线性扣 0-12 分；
  // 超过 2cm 判不适配，之后每多 1cm 再扣 23 分，封顶 35 分。
  let height_diff = abs_double(garment.label_height_cm - body.height_cm)
  if height_diff > 2.0 {
    fits = false
    score -= deduction(12.0 + (height_diff - 2.0) * 23.0, 35)
    reasons.push(
      "标注身高与娃体相差超过2cm，衣长/裤长大概率不合",
    )
  } else if height_diff > 1.0 {
    score -= deduction((height_diff - 1.0) * 12.0, 12)
    reasons.push("标注身高与娃体相差1-2cm，注意衣长")
  } else {
    reasons.push("身高标注接近娃体")
  }

  // 胸围余量 = 成衣内围 - 娃体胸围。0.5cm 是无弹面料扣合的
  // 最低余量（缝份+扣子受力+呼吸量/造型蓬松）；1.0cm 以上舒适。
  // 0.5-1.0cm 线性扣 8-0 分；低于 0.5cm 判不适配，
  // 每少 0.1cm 再扣约 5.4 分，余量为 0 时扣 35 分，封顶 45 分。
  let chest_ease = garment.chest_cm - body.chest_cm
  let chest_min_ease = match fabric {
    Woven => 0.5
    SlightStretch => 0.0
    KnitStretch => -1.0
  }
  if chest_ease < chest_min_ease {
    fits = false
    score -= deduction(8.0 + (chest_min_ease - chest_ease) * 54.0, 45)
    reasons.push("成衣胸围余量不足，壮男体容易卡胸/扣不上")
  } else if chest_ease < 1.0 {
    score -= deduction((1.0 - chest_ease) * 16.0, 8)
    reasons.push("胸围余量偏小，贴身或偏紧")
  } else if chest_ease > 4.0 {
    score -= deduction((chest_ease - 4.0) * 6.0, 18)
    reasons.push("胸围余量超过4cm，会偏宽松")
  } else {
    reasons.push("胸围余量合适")
  }

  // 腰围余量同理：0.3cm 是裤腰/裙腰扣合最低余量，
  // 0.8cm 以上舒适。0.3-0.8cm 线性扣 6-0 分；
  // 低于 0.3cm 判不适配，每少 0.1cm 再扣 8 分，
  // 余量为 0 时扣 30 分，封顶 40 分。
  let waist_ease = garment.waist_cm - body.waist_cm
  let waist_min_ease = match fabric {
    Woven => 0.3
    SlightStretch => -0.5
    KnitStretch => -1.0
  }
  if waist_ease < waist_min_ease {
    fits = false
    score -= deduction(6.0 + (waist_min_ease - waist_ease) * 80.0, 40)
    reasons.push("成衣腰围余量不足，裤腰/裙腰容易扣不上")
  } else if waist_ease < 0.8 {
    score -= deduction((0.8 - waist_ease) * 12.0, 6)
    reasons.push("腰围余量偏小，贴身或偏紧")
  } else if waist_ease > 3.5 {
    score -= deduction((waist_ease - 3.5) * 6.0, 14)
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
    "适配（尺寸余量指数 \{v.score}）"
  } else {
    "不适配（尺寸余量指数 \{v.score}）"
  }
  let mut out = head
  for r in v.reasons {
    out = out + "\n- " + r
  }
  out
}

///|
/// 卖家尺寸标注口径：成衣围度、平铺宽度、适用体型围度不可混用。
#derive(Eq, Debug)
pub(all) enum MeasurementBasis {
  GarmentCircumference
  FlatWidth
  ApplicableBody
}

///|
/// 把卖家标注统一为可比较围度。平铺宽度乘 2；适用体型为打版体型围度，
/// 与娃体比较时超出即意味着娃体大于打版体型，需结合面料弹性判断。
pub fn normalize_circumference(
  value_cm : Double,
  basis : MeasurementBasis,
) -> Double {
  match basis {
    GarmentCircumference => value_cm
    FlatWidth => circumference_from_flat_width(value_cm)
    ApplicableBody => value_cm
  }
}

///|
/// 袖长判断。测量口径：肩线（肩峰）到袖口的直线长度，不含挽起部分；
/// 「袖子到领子」等含半肩宽的量法不可直接套用（四分开衫单边 16cm 即此类）。
/// 基准为已知合身袖长：SEN 特六衬衫 L 码袖长 11.3cm，袖口刚好到腕。
/// 阈值为单一样本校准的初步规则：差 ±0.5cm 合适；偏短扣分更重
/// （短了无法补），偏长可挽起只扣分不判死。
pub fn check_sleeve_length(
  reference_cm : Double,
  garment_cm : Double,
) -> Verdict {
  if reference_cm != reference_cm ||
    garment_cm != garment_cm ||
    reference_cm <= 0.0 ||
    garment_cm <= 0.0 ||
    reference_cm > 100.0 ||
    garment_cm > 100.0 {
    return {
      fits: false,
      score: 0,
      reasons: [
        "袖长必须是0到100cm之间的有效数值，请检查测量口径",
      ],
    }
  }
  let diff = garment_cm - reference_cm
  if diff < -1.5 {
    {
      fits: false,
      score: 100 - deduction(20.0 + (-diff - 1.5) * 20.0, 45),
      reasons: ["袖长比合身基准短超过1.5cm，袖口到不了手腕"],
    }
  } else if diff < -0.5 {
    {
      fits: true,
      score: 100 - deduction((-diff - 0.5) * 15.0, 15),
      reasons: ["袖长偏短，袖口在腕上"],
    }
  } else if diff <= 0.5 {
    {
      fits: true,
      score: 100,
      reasons: ["袖长合适（与合身基准差0.5cm内）"],
    }
  } else if diff <= 2.0 {
    {
      fits: true,
      score: 100 - deduction((diff - 0.5) * 8.0, 12),
      reasons: ["袖长偏长，可挽起"],
    }
  } else {
    {
      fits: true,
      score: 100 - deduction(12.0 + (diff - 2.0) * 10.0, 30),
      reasons: ["袖长明显过长，挽起也易堆积"],
    }
  }
}

///|
/// 肩宽判断。测量口径：两侧肩线最外缘直线距离。
/// 娃体肩宽 8.7cm（日月岛30）；SEN 衬衫肩线正为合身参照。
/// 无袖针织背心卖家肩宽 6.5cm 仍合身，说明针织/无袖不可套无弹阈值，
/// 故针织高弹只提示不判死。初步规则，样本少需更多校准。
pub fn check_shoulder_width(
  body_cm : Double,
  garment_cm : Double,
  fabric : Fabric,
) -> Verdict {
  if body_cm != body_cm ||
    garment_cm != garment_cm ||
    body_cm <= 0.0 ||
    garment_cm <= 0.0 ||
    body_cm > 100.0 ||
    garment_cm > 100.0 {
    return {
      fits: false,
      score: 0,
      reasons: ["肩宽必须是0到100cm之间的有效数值"],
    }
  }
  let diff = garment_cm - body_cm
  if diff < -0.5 {
    match fabric {
      KnitStretch =>
        {
          fits: true,
          score: 100 - deduction((-diff - 0.5) * 6.0, 12),
          reasons: ["肩宽偏窄，针织弹性可弥补，需确认袖窿"],
        }
      _ =>
        {
          fits: false,
          score: 100 - deduction(15.0 + (-diff - 0.5) * 15.0, 40),
          reasons: ["肩宽比娃体窄超过0.5cm，肩部大概率卡住"],
        }
    }
  } else if diff < 0.0 {
    {
      fits: true,
      score: 100 - deduction(-diff * 16.0, 8),
      reasons: ["肩宽略窄，肩部偏紧"],
    }
  } else if diff > 2.0 {
    {
      fits: true,
      score: 100 - deduction((diff - 2.0) * 6.0, 12),
      reasons: ["肩宽余量过大，肩线会垮"],
    }
  } else {
    { fits: true, score: 100, reasons: ["肩宽合适"], }
  }
}
