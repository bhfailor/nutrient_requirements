class NutrientRequirementCalculator
  Result = Data.define(:success?, :errors, :sex, :age, :height, :weight, :age_range, :requirements)
  Requirement = Data.define(:name, :amount, :unit, :reference)

  AGE_GROUPS = [
    { label: "9-13 years", min: 9, max: 13, key: :age_9_13 },
    { label: "14-18 years", min: 14, max: 18, key: :age_14_18 },
    { label: "19-30 years", min: 19, max: 30, key: :age_19_30 },
    { label: "31-50 years", min: 31, max: 50, key: :age_31_50 },
    { label: "51-70 years", min: 51, max: 70, key: :age_51_70 },
    { label: "71+ years", min: 71, max: Float::INFINITY, key: :age_71_plus }
  ].freeze

  BASE_REQUIREMENTS = {
    vitamins: [
      ["Vitamin A", "mcg RAE", "RDA", { male: 900, female: 700 }],
      ["Vitamin C", "mg", "RDA", { male: { age_9_13: 45, age_14_18: 75, default: 90 }, female: { age_9_13: 45, age_14_18: 65, default: 75 } }],
      ["Vitamin D", "mcg", "RDA", { default: { age_71_plus: 20, default: 15 } }],
      ["Vitamin E", "mg", "RDA", { default: { age_9_13: 11, default: 15 } }],
      ["Vitamin K", "mcg", "AI", { male: { age_9_13: 60, age_14_18: 75, default: 120 }, female: { age_9_13: 60, age_14_18: 75, default: 90 } }],
      ["Thiamin", "mg", "RDA", { male: { age_9_13: 0.9, default: 1.2 }, female: { age_9_13: 0.9, age_14_18: 1.0, default: 1.1 } }],
      ["Riboflavin", "mg", "RDA", { male: { age_9_13: 0.9, default: 1.3 }, female: { age_9_13: 0.9, age_14_18: 1.0, default: 1.1 } }],
      ["Niacin", "mg NE", "RDA", { male: { age_9_13: 12, default: 16 }, female: { age_9_13: 12, default: 14 } }],
      ["Vitamin B6", "mg", "RDA", { male: { age_9_13: 1.0, age_51_70: 1.7, age_71_plus: 1.7, default: 1.3 }, female: { age_9_13: 1.0, age_14_18: 1.2, age_51_70: 1.5, age_71_plus: 1.5, default: 1.3 } }],
      ["Folate", "mcg DFE", "RDA", { default: { age_9_13: 300, default: 400 } }],
      ["Vitamin B12", "mcg", "RDA", { default: { age_9_13: 1.8, default: 2.4 } }],
      ["Biotin", "mcg", "AI", { default: { age_9_13: 20, age_14_18: 25, default: 30 } }],
      ["Pantothenic acid", "mg", "AI", { default: { age_9_13: 4, default: 5 } }],
      ["Choline", "mg", "AI", { male: { age_9_13: 375, default: 550 }, female: { age_9_13: 375, age_14_18: 400, default: 425 } }]
    ],
    minerals: [
      ["Calcium", "mg", "RDA", { male: { age_9_13: 1_300, age_14_18: 1_300, age_71_plus: 1_200, default: 1_000 }, female: { age_9_13: 1_300, age_14_18: 1_300, age_51_70: 1_200, age_71_plus: 1_200, default: 1_000 } }],
      ["Iron", "mg", "RDA", { male: { age_9_13: 8, age_14_18: 11, default: 8 }, female: { age_9_13: 8, age_14_18: 15, age_19_30: 18, age_31_50: 18, default: 8 } }],
      ["Magnesium", "mg", "RDA", { male: { age_9_13: 240, age_14_18: 410, age_19_30: 400, default: 420 }, female: { age_9_13: 240, age_14_18: 360, age_19_30: 310, default: 320 } }],
      ["Zinc", "mg", "RDA", { male: { age_9_13: 8, default: 11 }, female: { age_9_13: 8, age_14_18: 9, default: 8 } }],
      ["Iodine", "mcg", "RDA", { default: { age_9_13: 120, default: 150 } }],
      ["Selenium", "mcg", "RDA", { default: { age_9_13: 40, default: 55 } }],
      ["Copper", "mcg", "RDA", { default: { age_9_13: 700, age_14_18: 890, default: 900 } }],
      ["Manganese", "mg", "AI", { male: { age_9_13: 1.9, age_14_18: 2.2, default: 2.3 }, female: { age_9_13: 1.6, default: 1.8 } }],
      ["Chromium", "mcg", "AI", { male: { age_9_13: 25, age_14_18: 35, age_51_70: 30, age_71_plus: 30, default: 35 }, female: { age_9_13: 21, age_14_18: 24, age_51_70: 20, age_71_plus: 20, default: 25 } }],
      ["Molybdenum", "mcg", "RDA", { default: { age_9_13: 34, age_14_18: 43, default: 45 } }],
      ["Phosphorus", "mg", "RDA", { default: { age_9_13: 1_250, age_14_18: 1_250, default: 700 } }],
      ["Potassium", "mg", "AI", { male: { age_9_13: 2_500, age_14_18: 3_000, default: 3_400 }, female: { age_9_13: 2_300, default: 2_600 } }],
      ["Sodium", "mg", "AI", { default: { age_51_70: 1_300, age_71_plus: 1_200, default: 1_500 } }],
      ["Chloride", "mg", "AI", { default: { age_51_70: 2_000, age_71_plus: 1_800, default: 2_300 } }],
      ["Fluoride", "mg", "AI", { male: { age_9_13: 2, age_14_18: 3, default: 4 }, female: { age_9_13: 2, default: 3 } }]
    ]
  }.freeze

  VALID_SEXES = %w[male female].freeze

  def initialize(sex:, age:, height:, weight:)
    @sex = sex.to_s.downcase
    @age = age.to_i
    @height = height.to_s
    @weight = weight.to_s
  end

  def call
    errors = validation_errors
    return failure(errors) if errors.any?

    Result.new(
      success?: true,
      errors: [],
      sex: sex,
      age: age,
      height: height,
      weight: weight,
      age_range: age_group.fetch(:label),
      requirements: requirements
    )
  end

  private

  attr_reader :sex, :age, :height, :weight

  def validation_errors
    errors = []
    errors << "Sex must be male or female" unless VALID_SEXES.include?(sex)
    errors << "Age must be 9 or older" unless age >= 9
    errors
  end

  def failure(errors)
    Result.new(
      success?: false,
      errors: errors,
      sex: sex,
      age: age,
      height: height,
      weight: weight,
      age_range: nil,
      requirements: []
    )
  end

  def age_group
    @age_group ||= AGE_GROUPS.find { |group| age.between?(group.fetch(:min), group.fetch(:max)) }
  end

  def requirements
    BASE_REQUIREMENTS.flat_map do |_category, rows|
      rows.map do |name, unit, reference, values|
        Requirement.new(
          name: name,
          amount: amount_for(values),
          unit: unit,
          reference: reference
        )
      end
    end
  end

  def amount_for(values)
    sex_values = values.fetch(sex.to_sym) { values.fetch(:default) }
    return sex_values unless sex_values.is_a?(Hash)

    sex_values.fetch(age_group.fetch(:key), sex_values.fetch(:default))
  end
end
