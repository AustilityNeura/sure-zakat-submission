class ZakatReview::ObligationBreakdown
  Category = Data.define(:key, :due, :percent, :eligible, :mature, :rate, :assets)
  Asset = Data.define(:name, :metal, :eligible, :mature)
  EXCLUDED = %i[exempt debt disposed].freeze
  UNRESOLVED = %i[unknown insufficient religious_review outside_scope].freeze

  attr_reader :currency, :total, :categories, :excluded, :pending, :unresolved

  def initialize(report:, total:, currency:, excluded: [], unresolved: [])
    @currency, @total = currency, total
    rows = report&.rows.to_a
    metals = report&.metal_lots&.rows.to_a
    @excluded = (excluded + rows.select { |row| EXCLUDED.include?(row[:classification]) }.pluck(:name) +
      report&.scope_rows.to_a.select { |row| row[:classification] == :debt }.pluck(:name) +
      metals.select { |row| row[:status] == :exempt }.map { |row| metal_label(row) }).compact_blank.uniq
    @pending = (rows.select { |row| row[:pending]&.positive? || row[:classification] == :pending }.pluck(:name) +
      metals.select { |row| row[:status] == :pending }.map { |row| metal_label(row) }).compact_blank.uniq
    @unresolved = (unresolved + rows.select { |row| UNRESOLVED.include?(row[:classification]) || row[:unknown]&.positive? }.pluck(:name) +
      report&.scope_rows.to_a.reject { |row| row[:classification] == :debt }.pluck(:name) +
      metals.select { |row| UNRESOLVED.include?(row[:status]) }.map { |row| metal_label(row) }).compact_blank.uniq - @excluded
    @categories = []
    calculation = report&.calculation
    return unless calculation && total && calculation.total == total

    scale = 10**Money::Currency.new(currency).default_precision
    due = apportion(calculation.due.transform_values { |value| value * scale })
    shares = total.positive? ? apportion(calculation.due.transform_values { |value| value * 100 / total }) : {}
    @categories = calculation.amounts.filter_map do |key, (eligible, mature)|
      assets = assets_for(key, rows, metals)
      next unless eligible.positive? || due.fetch(key).positive? || assets.any?

      rate = calculation.due.fetch(key).positive? ? ZakatReview::Calculation::RATE : nil
      Category.new(key, BigDecimal(due.fetch(key)) / scale, shares.fetch(key, 0), eligible, mature, rate, assets)
    end
  end

  private
    # Allocate the display units so rounded rows add up to the rounded total.
    def apportion(values)
      units = values.transform_values(&:floor)
      remainder = values.values.sum.round - units.values.sum
      values.keys.sort_by { |key| [ units.fetch(key) - values.fetch(key), key ] }.first(remainder).each do |key|
        units[key] += 1
      end
      units
    end

    def assets_for(key, rows, metals)
      if ZakatReview::MetalLots::METALS.include?(key)
        return metals.filter_map do |row|
          next unless row[:metal] == key && row[:status].in?(%i[mature pending unknown])

          Asset.new(row[:label], key, row[:value], row[:status] == :mature ? row[:value] : 0)
        end
      end

      rows.filter_map do |row|
        kind = row[:kind] == "receivable" ? "trade" : row[:kind]
        next unless kind == key && row[:rate] && row[:owned] && !EXCLUDED.include?(row[:classification])
        next if key == "trade" && !row[:classification].in?(%i[mature pending])

        Asset.new(row[:name], nil, row[:owned] * row[:rate], row[:mature].to_d * row[:rate])
      end
    end

    def metal_label(row)
      row[:label].presence || row[:metal].to_sym
    end
end
