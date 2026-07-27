class RequirementsController < ApplicationController
  def new
    @input = default_input
  end

  def create
    @input = requirement_params.to_h
    @result = NutrientRequirementCalculator.new(**calculator_attributes).call

    respond_to do |format|
      if @result.success?
        format.html { render :show }
        format.json { render json: result_json }
      else
        format.html do
          flash.now[:alert] = @result.errors.to_sentence
          render :new, status: :unprocessable_content
        end
        format.json { render json: { errors: @result.errors }, status: :unprocessable_content }
      end
    end
  end

  private

  def default_input
    {
      "sex" => "female",
      "age" => "",
      "height" => "5 ft 8 in",
      "weight" => "150 lb"
    }
  end

  def calculator_attributes
    {
      sex: @input["sex"],
      age: @input["age"],
      height: @input["height"],
      weight: @input["weight"]
    }
  end

  def requirement_params
    params.require(:requirement).permit(:sex, :age, :height, :weight)
  end

  def result_json
    {
      sex: @result.sex,
      age: @result.age,
      height: @result.height,
      weight: @result.weight,
      age_range: @result.age_range,
      requirements: @result.requirements.map do |requirement|
        {
          name: requirement.name,
          amount: requirement.amount,
          unit: requirement.unit,
          reference: requirement.reference
        }
      end
    }
  end
end
