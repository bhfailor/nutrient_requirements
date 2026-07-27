require "test_helper"

class NutrientRequirementCalculatorTest < ActiveSupport::TestCase
  test "returns requirements for matching sex and age range" do
    result = NutrientRequirementCalculator.new(
      sex: "female",
      age: "35",
      height: "5 ft 6 in",
      weight: "140 lb"
    ).call

    assert result.success?
    assert_equal "31-50 years", result.age_range
    assert_equal "5 ft 6 in", result.height
    assert_equal "140 lb", result.weight

    iron = result.requirements.find { |requirement| requirement.name == "Iron" }
    assert_equal 18, iron.amount
    assert_equal "mg", iron.unit
    assert_equal "RDA", iron.reference
  end

  test "uses older adult age range values" do
    result = NutrientRequirementCalculator.new(sex: "male", age: 72, height: "", weight: "").call

    assert result.success?
    assert_equal "71+ years", result.age_range

    vitamin_d = result.requirements.find { |requirement| requirement.name == "Vitamin D" }
    calcium = result.requirements.find { |requirement| requirement.name == "Calcium" }

    assert_equal 20, vitamin_d.amount
    assert_equal 1_200, calcium.amount
  end

  test "rejects unsupported inputs" do
    result = NutrientRequirementCalculator.new(sex: "unknown", age: 4, height: "", weight: "").call

    assert_not result.success?
    assert_includes result.errors, "Sex must be male or female"
    assert_includes result.errors, "Age must be 9 or older"
  end
end
