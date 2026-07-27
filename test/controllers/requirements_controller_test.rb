require "test_helper"

class RequirementsControllerTest < ActionDispatch::IntegrationTest
  test "shows the home form" do
    get root_path

    assert_response :success
    assert_select "#requirements-app[data-endpoint=?]", requirements_path(format: :json)
    assert_includes response.body, "5 ft 8 in"
    assert_includes response.body, "150 lb"
  end

  test "creates a calculation and returns json results" do
    post requirements_path(format: :json), params: {
      requirement: {
        sex: "male",
        age: "44",
        height: "70 in",
        weight: "180 lb"
      }
    }

    assert_response :success

    body = response.parsed_body
    assert_equal "male", body["sex"]
    assert_equal 44, body["age"]
    assert_equal "70 in", body["height"]
    assert_equal "180 lb", body["weight"]

    vitamin_a = body["requirements"].find { |requirement| requirement["name"] == "Vitamin A" }
    assert_equal 900, vitamin_a["amount"]
    assert_equal "mcg RAE", vitamin_a["unit"]
  end

  test "creates an html calculation and renders fallback results" do
    post requirements_path, params: {
      requirement: {
        sex: "male",
        age: "44",
        height: "70 in",
        weight: "180 lb"
      }
    }

    assert_response :success
    assert_select "h1", "Daily requirements"
    assert_select "td", "Vitamin A"
    assert_select "td", text: /900 mcg RAE/
    assert_select "dd", "70 in"
    assert_select "dd", "180 lb"
  end

  test "rerenders form for invalid input" do
    post requirements_path, params: {
      requirement: {
        sex: "female",
        age: "3",
        height: "",
        weight: ""
      }
    }

    assert_response :unprocessable_content
    assert_select ".alert", text: /Age must be 9 or older/
  end

  test "returns json errors for invalid input" do
    post requirements_path(format: :json), params: {
      requirement: {
        sex: "female",
        age: "3",
        height: "",
        weight: ""
      }
    }

    assert_response :unprocessable_content
    assert_includes response.parsed_body["errors"], "Age must be 9 or older"
  end
end
