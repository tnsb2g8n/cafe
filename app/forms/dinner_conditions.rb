# 晩ごはんの提案を頼むときの条件（質問への答え）。テーブルは持たず、入力値の検証だけを行う。
# 選択式の項目は空なら「おまかせ」
class DinnerConditions
  include ActiveModel::Model
  include ActiveModel::Attributes

  MOODS = {
    "hearty" => "がっつり食べたい",
    "light" => "さっぱりしたい",
    "warm" => "あったまりたい",
    "gentle" => "やさしい味がいい"
  }.freeze
  MAINS = { "meat" => "肉", "fish" => "魚", "egg_tofu" => "卵・豆腐" }.freeze
  GENRES = { "japanese" => "和食", "western" => "洋食", "chinese" => "中華" }.freeze
  STYLES = { "rice" => "ごはん＋おかず", "bowl" => "丼・ワンプレート", "noodles" => "麺" }.freeze

  MAX_EXCLUDES = 20

  attribute :mood, :string
  attribute :main, :string
  attribute :genre, :string
  attribute :style, :string
  attribute :request, :string # 食べたいもの（自由入力）
  attribute :avoid, :string   # 避けたいもの（苦手な食材・アレルギー など）
  # 「ほかの案」用。すでに提案されたメニュー名
  attribute :exclude, default: -> { [] }

  validates :mood, inclusion: { in: MOODS.keys }, allow_blank: true
  validates :main, inclusion: { in: MAINS.keys }, allow_blank: true
  validates :genre, inclusion: { in: GENRES.keys }, allow_blank: true
  validates :style, inclusion: { in: STYLES.keys }, allow_blank: true
  validates :request, :avoid, length: { maximum: 200 }
  validate :exclude_within_limit

  def mood_label = MOODS.fetch(mood.to_s, "おまかせ")
  def main_label = MAINS.fetch(main.to_s, "おまかせ")
  def genre_label = GENRES.fetch(genre.to_s, "おまかせ")
  def style_label = STYLES.fetch(style.to_s, "おまかせ")

  def exclude_names
    Array(exclude).map { it.to_s.strip }.compact_blank.uniq
  end

  private

  def exclude_within_limit
    errors.add(:exclude, "は#{MAX_EXCLUDES}件以内にしてください") if exclude_names.size > MAX_EXCLUDES
  end
end
